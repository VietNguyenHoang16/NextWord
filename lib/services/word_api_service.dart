import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/word_model.dart';
import '../models/word_set.dart';

class WordApiService {
  final Uri baseUri;
  final http.Client _client;

  WordApiService({required String baseUrl, http.Client? client})
    : baseUri = Uri.parse(
        baseUrl.endsWith('/')
            ? baseUrl.substring(0, baseUrl.length - 1)
            : baseUrl,
      ),
      _client = client ?? http.Client();

  static const _defaultUrl = 'https://nextword-api.onrender.com';

  static WordApiService fromEnvironment() {
    const apiUrl = String.fromEnvironment('NEXTWORD_API_URL');
    final url = apiUrl.trim().isNotEmpty ? apiUrl.trim() : _defaultUrl;
    return WordApiService(baseUrl: url);
  }

  bool get isConfigured => baseUri.toString().isNotEmpty;

  Future<List<WordSet>> fetchSets() async {
    final response = await _get('/sets');
    final data = jsonDecode(_body(response)) as List<dynamic>;
    return data
        .map((item) => WordSet.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<WordSet> createSet(String name) async {
    final response = await _post('/sets', {'name': name});
    return WordSet.fromJson(
      jsonDecode(_body(response)) as Map<String, dynamic>,
    );
  }

  Future<void> deleteSet(String id) async {
    await _delete('/sets/$id');
  }

  Future<List<WordModel>> fetchWords(String setId) async {
    final response = await _get('/sets/$setId/words');
    final data = jsonDecode(_body(response)) as List<dynamic>;
    return data
        .map((item) => WordModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveWord(WordModel word) async {
    await _post('/words', word.toJson());
  }

  Future<void> deleteWord(String id, String setId) async {
    await _delete('/sets/$setId/words/$id');
  }

  Future<void> deleteAllWordsForSet(String setId) async {
    await _delete('/sets/$setId/words');
  }

  Future<Map<String, dynamic>> fetchSync(DateTime? since) async {
    final query = since != null ? '?since=${since.toUtc().toIso8601String()}' : '';
    final response = await _get('/sync$query');
    return jsonDecode(_body(response)) as Map<String, dynamic>;
  }

  Future<http.Response> _get(String path) async {
    final response = await _client
        .get(_uri(path), headers: _headers)
        .timeout(const Duration(seconds: 12));
    _throwIfBad(response);
    return response;
  }

  Future<http.Response> _post(String path, Map<String, dynamic> json) async {
    final response = await _client
        .post(_uri(path), headers: _headers, body: jsonEncode(json))
        .timeout(const Duration(seconds: 12));
    _throwIfBad(response);
    return response;
  }

  Future<http.Response> _delete(String path) async {
    final response = await _client
        .delete(_uri(path), headers: _headers)
        .timeout(const Duration(seconds: 12));
    _throwIfBad(response);
    return response;
  }

  Uri _uri(String path) =>
      baseUri.resolve(path.startsWith('/') ? path : '/$path');

  Map<String, String> get _headers => const {
    'Accept': 'application/json',
    'Content-Type': 'application/json; charset=utf-8',
  };

  String _body(http.Response response) => utf8.decode(response.bodyBytes);

  void _throwIfBad(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    throw WordApiException(response.statusCode, _body(response));
  }
}

class WordApiException implements Exception {
  final int statusCode;
  final String body;

  WordApiException(this.statusCode, this.body);

  @override
  String toString() => 'API error $statusCode: $body';
}
