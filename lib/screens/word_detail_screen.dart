import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/word_model.dart';
import '../providers/word_provider.dart';

class WordDetailScreen extends StatelessWidget {
  final WordModel word;
  final String setName;

  const WordDetailScreen({super.key, required this.word, this.setName = ''});

  List<String> get _typeList {
    if (word.definitions.isEmpty) return [];
    final first = word.definitions[0];
    if (first.contains('Danh từ') ||
        first.contains('Động từ') ||
        first.contains('Tính từ') ||
        first.contains('Trạng từ') ||
        first.contains(',')) {
      return first.split(', ').map((t) => t.trim()).toList();
    }
    return [];
  }

  List<String> get _vietnameseMeanings {
    if (word.definitions.isEmpty) return [];
    if (_typeList.isNotEmpty) {
      final meanings = <String>[];
      for (int i = 1; i < word.definitions.length; i++) {
        final def = word.definitions[i];
        if (!def.contains('Danh từ') &&
            !def.contains('Động từ') &&
            !def.contains('Tính từ') &&
            !def.contains('Trạng từ')) {
          meanings.add(def);
        }
      }
      return meanings;
    }
    return word.definitions;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        title: const Text('Chi tiết từ'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (setName.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Icon(
                      Icons.folder_outlined,
                      size: 14,
                      color: Colors.grey[500],
                    ),
                    const SizedBox(width: 4),
                    Text(
                      setName,
                      style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                    ),
                  ],
                ),
              ),
            Row(
              children: [
                const Text('🇬🇧 ', style: TextStyle(fontSize: 24)),
                Expanded(
                  child: Text(
                    word.word,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A2E),
                    ),
                  ),
                ),
              ],
            ),
            if (word.phonetic.isNotEmpty || _typeList.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (word.phonetic.isNotEmpty)
                    Chip(
                      label: Text(
                        word.phonetic,
                        style: const TextStyle(fontSize: 12),
                      ),
                      backgroundColor: const Color(0xFFE8E8E8),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ),
                  ..._typeList.map(
                    (type) => Chip(
                      label: Text(
                        type,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white,
                        ),
                      ),
                      backgroundColor: _chipColor(type),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ),
            ],
            if (_vietnameseMeanings.isNotEmpty) ...[
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0EDFF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFD5CCF7)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Text('🇻🇳 ', style: TextStyle(fontSize: 16)),
                        Text(
                          'Nghĩa tiếng Việt',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF5B4FC4),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    for (var i = 0; i < _vietnameseMeanings.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          _vietnameseMeanings[i],
                          style: TextStyle(
                            fontSize: i == 0 ? 20 : 14,
                            fontWeight: i == 0
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: i == 0
                                ? const Color(0xFF1A1A2E)
                                : const Color(0xFF666666),
                            height: 1.5,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _chipColor(String type) {
    switch (type) {
      case 'Danh từ':
        return const Color(0xFF4CAF50);
      case 'Động từ':
        return const Color(0xFF2196F3);
      case 'Tính từ':
        return const Color(0xFFFF9800);
      case 'Trạng từ':
        return const Color(0xFF9C27B0);
      default:
        return const Color(0xFF607D8B);
    }
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa từ'),
        content: Text('Bạn muốn xóa "${word.word}" khỏi danh sách?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () {
              context.read<WordProvider>().deleteWord(word.id);
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
  }
}
