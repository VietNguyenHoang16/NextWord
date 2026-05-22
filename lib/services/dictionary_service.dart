import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../models/word_model.dart';

class DictionaryService {
  static const _dictUrl = 'https://api.dictionaryapi.dev/api/v2/entries/en';

  const DictionaryService();

  Future<WordModel> lookupWord(String word) async {
    final cleanWord = word.trim().toLowerCase();
    if (cleanWord.isEmpty) {
      throw Exception('Vui lòng nhập từ');
    }

    List<String> translations;
    try {
      translations = await _fetchTranslation(cleanWord);
    } catch (_) {
      translations = <String>[];
    }

    Map<String, dynamic>? dictData;
    try {
      dictData = await _fetchDictionary(cleanWord);
    } catch (_) {
      dictData = null;
    }

    if (translations.isEmpty && dictData == null) {
      throw Exception('Không tìm thấy nghĩa tiếng Việt');
    }

    return _buildWordModel(cleanWord, translations, dictData);
  }

  Future<List<String>> _fetchTranslation(String word) async {
    final translations = await _fetchGoogleTranslate(word);
    if (translations.isNotEmpty) return translations;

    return _fetchMyMemory(word);
  }

  Future<List<String>> _fetchGoogleTranslate(String word) async {
    try {
      final uri =
          Uri.parse(
            'https://translate.googleapis.com/translate_a/single',
          ).replace(
            queryParameters: {
              'client': 'gtx',
              'sl': 'en',
              'tl': 'vi',
              'dt': 't',
              'q': word,
            },
          );

      final response = await http
          .get(
            uri,
            headers: {
              'User-Agent':
                  'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return <String>[];

      final data = jsonDecode(response.body) as List<dynamic>;
      if (data.isEmpty || data[0] == null) return <String>[];

      final result = <String>[];
      final mainBlock = data[0] as List<dynamic>;
      for (final item in mainBlock) {
        if (item is List && item.length >= 2) {
          final translated = (item[0] as String).trim();
          if (translated.isNotEmpty &&
              translated.toLowerCase() != word.toLowerCase()) {
            result.add(translated);
          }
        }
      }
      return result;
    } catch (_) {
      return <String>[];
    }
  }

  Future<List<String>> _fetchMyMemory(String word) async {
    try {
      final uri = Uri.parse(
        'https://api.mymemory.translated.net/get',
      ).replace(queryParameters: {'q': word, 'langpair': 'en|vi'});

      final response = await http.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return <String>[];

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final responseData = data['responseData'] as Map<String, dynamic>?;
      final translatedText = responseData?['translatedText'] as String?;

      if (translatedText != null &&
          translatedText.isNotEmpty &&
          translatedText.toLowerCase() != word.toLowerCase()) {
        return [translatedText.trim()];
      }
      return <String>[];
    } catch (_) {
      return <String>[];
    }
  }

  Future<Map<String, dynamic>?> _fetchDictionary(String word) async {
    try {
      final uri = Uri.parse('$_dictUrl/$word');
      final response = await http.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return null;

      final data = jsonDecode(response.body) as List<dynamic>;
      if (data.isEmpty) return null;

      final entry = data[0] as Map<String, dynamic>;

      final phonetic =
          (entry['phonetic'] as String?) ??
          (entry['phonetics'] is List && (entry['phonetics'] as List).isNotEmpty
              ? ((entry['phonetics'] as List).firstWhere(
                          (p) => (p['text'] as String?)?.isNotEmpty == true,
                          orElse: () => {'text': ''},
                        )['text']
                        as String?) ??
                    ''
              : '');

      final wordTypes = <String>[];
      final meanings = <Map<String, String>>[];

      final meaningsList = entry['meanings'] as List<dynamic>? ?? [];
      for (final meaning in meaningsList) {
        final pos = meaning['partOfSpeech'] as String? ?? '';
        final defs = meaning['definitions'] as List<dynamic>? ?? [];

        final typeLabel = _posLabel(pos);
        if (typeLabel.isNotEmpty && !wordTypes.contains(typeLabel)) {
          wordTypes.add(typeLabel);
        }

        for (final def in defs.take(2)) {
          final defText = def['definition'] as String? ?? '';
          if (defText.isNotEmpty) {
            meanings.add({'type': typeLabel, 'definition': defText});
          }
        }
        if (meanings.length >= 5) break;
      }

      return {
        'phonetic': phonetic,
        'wordTypes': wordTypes,
        'meanings': meanings,
      };
    } catch (_) {
      return null;
    }
  }

  String _posLabel(String pos) {
    switch (pos.toLowerCase()) {
      case 'noun':
        return 'Danh từ';
      case 'verb':
        return 'Động từ';
      case 'adjective':
        return 'Tính từ';
      case 'adverb':
        return 'Trạng từ';
      case 'pronoun':
        return 'Đại từ';
      case 'preposition':
        return 'Giới từ';
      case 'conjunction':
        return 'Liên từ';
      case 'interjection':
        return 'Thán từ';
      case 'article':
        return 'Mạo từ';
      case 'numeral':
        return 'Số từ';
      case 'determiner':
        return 'Từ hạn định';
      case 'exclamation':
        return 'Thán từ';
      default:
        return pos.isNotEmpty ? pos : '';
    }
  }

  WordModel _buildWordModel(
    String word,
    List<String> translations,
    Map<String, dynamic>? dictData,
  ) {
    final phonetic = dictData?['phonetic'] as String? ?? '';
    final wordTypes = (dictData?['wordTypes'] as List<String>?) ?? <String>[];
    final dictMeanings =
        (dictData?['meanings'] as List<Map<String, String>>?) ??
        <Map<String, String>>[];

    final definitions = <String>[];

    if (wordTypes.isNotEmpty) {
      definitions.add(wordTypes.join(', '));
    }

    if (translations.isNotEmpty) {
      definitions.add(translations.first);
      if (translations.length > 1 && translations[1] != translations.first) {
        definitions.addAll(translations.sublist(1).take(2).map((t) => t));
      }
    } else if (dictMeanings.isNotEmpty) {
      definitions.add(dictMeanings.first['definition'] ?? '');
    }

    final examples = <String>[];
    if (dictMeanings.isNotEmpty) {
      for (final m in dictMeanings.take(5)) {
        final type = m['type'] ?? '';
        final def = m['definition'] ?? '';
        if (type.isNotEmpty) {
          examples.add('[$type] $def');
        } else {
          examples.add(def);
        }
      }
    }

    return WordModel(
      id: const Uuid().v4(),
      word: word,
      phonetic: phonetic,
      definitions: definitions,
      examples: examples,
      savedAt: DateTime.now(),
    );
  }
}
