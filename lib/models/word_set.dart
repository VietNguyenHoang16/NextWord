import 'dart:convert';

import '../utils/vietnamese_text.dart';

class WordSet {
  final String id;
  final String name;
  final DateTime createdAt;
  final bool isDefault;

  WordSet({
    required this.id,
    required this.name,
    required this.createdAt,
    this.isDefault = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'createdAt': createdAt.toIso8601String(),
    'isDefault': isDefault,
  };

  factory WordSet.fromJson(Map<String, dynamic> json) => WordSet(
    id: json['id'] as String,
    name: repairVietnameseText(json['name'] as String),
    createdAt: DateTime.parse(json['createdAt'] as String),
    isDefault: json['isDefault'] as bool? ?? false,
  );

  static String encodeJsonList(List<WordSet> sets) =>
      jsonEncode(sets.map((s) => s.toJson()).toList());

  static List<WordSet> decodeJsonList(String jsonStr) {
    final list = jsonDecode(jsonStr) as List<dynamic>;
    return list
        .map((e) => WordSet.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
