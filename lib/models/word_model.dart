import 'dart:convert';

import '../utils/vietnamese_text.dart';

class WordModel {
  final String id;
  final String word;
  final String phonetic;
  final List<String> definitions;
  final List<String> examples;
  final DateTime savedAt;
  final String setId;

  WordModel({
    required this.id,
    required this.word,
    required this.phonetic,
    required this.definitions,
    required this.examples,
    required this.savedAt,
    this.setId = '',
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'word': word,
    'phonetic': phonetic,
    'definitions': definitions,
    'examples': examples,
    'savedAt': savedAt.toIso8601String(),
    'setId': setId,
  };

  factory WordModel.fromJson(Map<String, dynamic> json) => WordModel(
    id: json['id'] as String,
    word: repairVietnameseText(json['word'] as String),
    phonetic: repairVietnameseText(json['phonetic'] as String? ?? ''),
    definitions:
        (json['definitions'] as List<dynamic>?)
            ?.map((e) => repairVietnameseText(e.toString()))
            .toList() ??
        [],
    examples:
        (json['examples'] as List<dynamic>?)
            ?.map((e) => repairVietnameseText(e.toString()))
            .toList() ??
        [],
    savedAt: DateTime.parse(json['savedAt'] as String),
    setId: json['setId'] as String? ?? '',
  );

  WordModel copyWith({String? setId}) => WordModel(
    id: id,
    word: word,
    phonetic: phonetic,
    definitions: definitions,
    examples: examples,
    savedAt: savedAt,
    setId: setId ?? this.setId,
  );

  static Map<String, dynamic> toErrorResult(String word, String error) => {
    'word': word,
    'phonetic': 'Nghĩa:',
    'definitions': <String>[],
    'examples': <String>[],
    'error': error,
  };

  Map<String, dynamic> toResultMap() => {
    'word': word,
    'phonetic': 'Nghĩa tiếng Việt:',
    'definitions': definitions,
    'examples': examples,
    'error': '',
  };

  static String encodeJsonList(List<WordModel> words) =>
      jsonEncode(words.map((w) => w.toJson()).toList());

  static List<WordModel> decodeJsonList(String jsonStr) {
    final list = jsonDecode(jsonStr) as List<dynamic>;
    return list
        .map((e) => WordModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
