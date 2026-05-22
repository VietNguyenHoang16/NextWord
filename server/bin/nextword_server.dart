import 'dart:convert';
import 'dart:io';

import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart';
import 'package:shelf_cors_headers/shelf_cors_headers.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:uuid/uuid.dart';

Future<void> main() async {
  final databaseUrl = Platform.environment['DATABASE_URL'];
  if (databaseUrl == null || databaseUrl.trim().isEmpty) {
    stderr.writeln('Missing DATABASE_URL environment variable.');
    exitCode = 64;
    return;
  }

  final db = Pool.withUrl(_postgresDriverUrl(databaseUrl.trim()));
  final repository = NextWordRepository(db);
  await repository.init();

  final router = Router()
    ..get('/health', (Request request) => _json({'ok': true}))
    ..get('/sets', (Request request) async => _json(await repository.getSets()))
    ..post('/sets', (Request request) async {
      final body = await _readJson(request);
      final name = (body['name'] as String? ?? '').trim();
      if (name.isEmpty) {
        return _json({'error': 'Name is required'}, status: 400);
      }
      return _json(await repository.createSet(name), status: 201);
    })
    ..delete('/sets/<id>', (Request request, String id) async {
      await repository.deleteSet(id);
      return _json({'ok': true});
    })
    ..get('/sets/<setId>/words', (Request request, String setId) async {
      return _json(await repository.getWords(setId));
    })
    ..delete('/sets/<setId>/words', (Request request, String setId) async {
      await repository.deleteWordsForSet(setId);
      return _json({'ok': true});
    })
    ..delete('/sets/<setId>/words/<id>', (
      Request request,
      String setId,
      String id,
    ) async {
      await repository.deleteWord(setId, id);
      return _json({'ok': true});
    })
    ..get('/sync', (Request request) async {
      final since = request.url.queryParameters['since'];
      final sinceDate = since != null ? DateTime.tryParse(since) : null;
      return _json(await repository.getChanges(sinceDate));
    })
    ..post('/words', (Request request) async {
      final body = await _readJson(request);
      await repository.upsertWord(body);
      return _json({'ok': true}, status: 201);
    });

  final handler = Pipeline()
      .addMiddleware(logRequests())
      .addMiddleware(
        corsHeaders(
          headers: {
            ACCESS_CONTROL_ALLOW_ORIGIN: '*',
            ACCESS_CONTROL_ALLOW_METHODS: 'GET, POST, DELETE, OPTIONS',
            ACCESS_CONTROL_ALLOW_HEADERS: 'Origin, Content-Type, Accept',
          },
        ),
      )
      .addHandler(_options(router.call));

  final port = int.tryParse(Platform.environment['PORT'] ?? '') ?? 8080;
  final server = await serve(handler, InternetAddress.anyIPv4, port);
  stdout.writeln(
    'NextWord API listening on http://${server.address.host}:$port',
  );
}

String _postgresDriverUrl(String databaseUrl) {
  final uri = Uri.parse(databaseUrl);
  final params = Map<String, String>.from(uri.queryParameters)
    ..remove('channel_binding');

  return uri
      .replace(queryParameters: params.isEmpty ? null : params)
      .toString();
}

Handler _options(Handler inner) {
  return (request) {
    if (request.method == 'OPTIONS') {
      return Response.ok(
        '',
        headers: {
          ACCESS_CONTROL_ALLOW_ORIGIN: '*',
          ACCESS_CONTROL_ALLOW_METHODS: 'GET, POST, DELETE, OPTIONS',
          ACCESS_CONTROL_ALLOW_HEADERS: 'Origin, Content-Type, Accept',
        },
      );
    }
    return inner(request);
  };
}

Future<Map<String, dynamic>> _readJson(Request request) async {
  final raw = await request.readAsString();
  if (raw.trim().isEmpty) return <String, dynamic>{};
  return jsonDecode(raw) as Map<String, dynamic>;
}

Response _json(Object data, {int status = 200}) {
  return Response(
    status,
    body: jsonEncode(data),
    headers: const {'Content-Type': 'application/json; charset=utf-8'},
  );
}

class NextWordRepository {
  final Pool db;

  NextWordRepository(this.db);

  Future<void> init() async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS word_sets (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        created_at TIMESTAMPTZ NOT NULL,
        is_default BOOLEAN NOT NULL DEFAULT FALSE
      );
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS words (
        id TEXT PRIMARY KEY,
        set_id TEXT NOT NULL REFERENCES word_sets(id) ON DELETE CASCADE,
        word TEXT NOT NULL,
        phonetic TEXT NOT NULL DEFAULT '',
        definitions JSONB NOT NULL DEFAULT '[]'::jsonb,
        examples JSONB NOT NULL DEFAULT '[]'::jsonb,
        saved_at TIMESTAMPTZ NOT NULL
      );
    ''');

    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS words_set_word_lower_idx
      ON words(set_id, lower(word));
    ''');

    await db.execute(
      Sql.named('''
        INSERT INTO word_sets (id, name, created_at, is_default)
        SELECT @id, @name, NOW(), TRUE
        WHERE NOT EXISTS (SELECT 1 FROM word_sets);
      '''),
      parameters: {'id': const Uuid().v4(), 'name': 'Mặc định'},
    );

    await db.execute('''
      UPDATE word_sets
      SET name = 'Mặc định'
      WHERE name IN ('Mac dinh', 'Máº·c Ä‘á»‹nh');
    ''');
  }

  Future<List<Map<String, dynamic>>> getSets() async {
    final rows = await db.execute('''
      SELECT id, name, created_at, is_default
      FROM word_sets
      ORDER BY is_default DESC, created_at ASC;
    ''');
    return rows.map((row) => _setJson(row.toColumnMap())).toList();
  }

  Future<Map<String, dynamic>> createSet(String name) async {
    final rows = await db.execute(
      Sql.named('''
        INSERT INTO word_sets (id, name, created_at, is_default)
        VALUES (@id, @name, NOW(), FALSE)
        RETURNING id, name, created_at, is_default;
      '''),
      parameters: {'id': const Uuid().v4(), 'name': name},
    );
    return _setJson(rows.first.toColumnMap());
  }

  Future<void> deleteSet(String id) async {
    await db.execute(
      Sql.named('DELETE FROM word_sets WHERE id = @id AND is_default = FALSE;'),
      parameters: {'id': id},
    );
  }

  Future<List<Map<String, dynamic>>> getWords(String setId) async {
    final rows = await db.execute(
      Sql.named('''
        SELECT id, word, phonetic, definitions, examples, saved_at, set_id
        FROM words
        WHERE set_id = @setId
        ORDER BY saved_at DESC;
      '''),
      parameters: {'setId': setId},
    );
    return rows.map((row) => _wordJson(row.toColumnMap())).toList();
  }

  Future<void> upsertWord(Map<String, dynamic> word) async {
    final setId = word['setId'] as String? ?? '';
    if (setId.isEmpty) {
      throw ArgumentError('setId is required');
    }

    await db.runTx((tx) async {
      await tx.execute(
        Sql.named('''
          DELETE FROM words
          WHERE set_id = @setId
            AND lower(word) = lower(@word)
            AND id <> @id;
        '''),
        parameters: {'setId': setId, 'word': word['word'], 'id': word['id']},
      );

      await tx.execute(
        Sql.named('''
          INSERT INTO words (
            id, set_id, word, phonetic, definitions, examples, saved_at
          )
          VALUES (
            @id,
            @setId,
            @word,
            @phonetic,
            CAST(@definitions AS jsonb),
            CAST(@examples AS jsonb),
            @savedAt
          )
          ON CONFLICT (id) DO UPDATE SET
            set_id = EXCLUDED.set_id,
            word = EXCLUDED.word,
            phonetic = EXCLUDED.phonetic,
            definitions = EXCLUDED.definitions,
            examples = EXCLUDED.examples,
            saved_at = EXCLUDED.saved_at;
        '''),
        parameters: {
          'id': word['id'],
          'setId': setId,
          'word': word['word'],
          'phonetic': word['phonetic'] ?? '',
          'definitions': jsonEncode(word['definitions'] ?? const []),
          'examples': jsonEncode(word['examples'] ?? const []),
          'savedAt': DateTime.parse(word['savedAt'] as String),
        },
      );
    });
  }

  Future<void> deleteWord(String setId, String id) async {
    await db.execute(
      Sql.named('DELETE FROM words WHERE set_id = @setId AND id = @id;'),
      parameters: {'setId': setId, 'id': id},
    );
  }

  Future<Map<String, dynamic>> getChanges(DateTime? since) async {
    if (since == null) {
      final sets = await getSets();
      final wordsBySet = <String, List<Map<String, dynamic>>>{};
      for (final set in sets) {
        wordsBySet[set['id'] as String] = await getWords(set['id'] as String);
      }
      return {'sets': sets, 'words': wordsBySet};
    }

    final setsResult = await db.execute(
      Sql.named('''
        SELECT id, name, created_at, is_default
        FROM word_sets
        WHERE created_at > @since
        ORDER BY is_default DESC, created_at ASC;
      '''),
      parameters: {'since': since.toUtc()},
    );
    final sets = setsResult
        .map((row) => _setJson(row.toColumnMap()))
        .toList();

    final wordsResult = await db.execute(
      Sql.named('''
        SELECT id, word, phonetic, definitions, examples, saved_at, set_id
        FROM words
        WHERE saved_at > @since
        ORDER BY saved_at DESC;
      '''),
      parameters: {'since': since.toUtc()},
    );

    final wordsBySet = <String, List<Map<String, dynamic>>>{};
    for (final row in wordsResult) {
      final word = _wordJson(row.toColumnMap());
      final setId = word['setId'] as String;
      wordsBySet.putIfAbsent(setId, () => []).add(word);
    }

    return {'sets': sets, 'words': wordsBySet};
  }

  Future<void> deleteWordsForSet(String setId) async {
    await db.execute(
      Sql.named('DELETE FROM words WHERE set_id = @setId;'),
      parameters: {'setId': setId},
    );
  }

  Map<String, dynamic> _setJson(Map<String, dynamic> row) {
    return {
      'id': row['id'],
      'name': row['name'],
      'createdAt': (row['created_at'] as DateTime).toIso8601String(),
      'isDefault': row['is_default'],
    };
  }

  Map<String, dynamic> _wordJson(Map<String, dynamic> row) {
    return {
      'id': row['id'],
      'word': row['word'],
      'phonetic': row['phonetic'] ?? '',
      'definitions': _jsonList(row['definitions']),
      'examples': _jsonList(row['examples']),
      'savedAt': (row['saved_at'] as DateTime).toIso8601String(),
      'setId': row['set_id'],
    };
  }

  List<dynamic> _jsonList(Object? value) {
    if (value is List) return value;
    if (value is String && value.isNotEmpty) {
      return jsonDecode(value) as List<dynamic>;
    }
    return const [];
  }
}
