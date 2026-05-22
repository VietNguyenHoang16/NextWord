import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/word_model.dart';
import '../providers/settings_provider.dart';
import '../screens/word_detail_screen.dart';

class WordListWidget extends StatelessWidget {
  final List<WordModel> words;

  const WordListWidget({super.key, required this.words});

  String _getPrimaryMeaning(WordModel word) {
    if (word.definitions.isEmpty) return '';
    if (word.definitions.length == 1) return word.definitions[0];
    final first = word.definitions[0];
    if (first.contains('Danh từ') ||
        first.contains('Động từ') ||
        first.contains('Tính từ') ||
        first.contains('Trạng từ') ||
        first.contains(',')) {
      return word.definitions.length > 1 ? word.definitions[1] : first;
    }
    return first;
  }

  @override
  Widget build(BuildContext context) {
    if (words.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.book_outlined, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'No saved words yet',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
            const SizedBox(height: 8),
            Text(
              'Start the overlay and tap + to save words',
              style: TextStyle(fontSize: 13, color: Colors.grey[500]),
            ),
          ],
        ),
      );
    }

    final dateFormat = DateFormat('MMM d, yyyy');

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: words.length,
      itemBuilder: (context, index) {
        final word = words[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
          color: Colors.white,
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    word.word,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A2E),
                    ),
                  ),
                ),
                if (word.phonetic.isNotEmpty)
                  Text(
                    word.phonetic,
                    style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                  ),
              ],
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (word.definitions.length > 1 &&
                    (word.definitions[0].contains('Danh từ') ||
                        word.definitions[0].contains('Động từ') ||
                        word.definitions[0].contains('Tính từ') ||
                        word.definitions[0].contains('Trạng từ') ||
                        word.definitions[0].contains(',')))
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      word.definitions[0],
                      style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('🇻🇳 ', style: TextStyle(fontSize: 12)),
                      Expanded(
                        child: Text(
                          _getPrimaryMeaning(word),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Color(0xFF5B4FC4),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    dateFormat.format(word.savedAt),
                    style: TextStyle(fontSize: 11, color: Colors.grey[400]),
                  ),
                ),
              ],
            ),
            trailing: const Icon(Icons.chevron_right, color: Colors.grey),
            onTap: () {
              final settings = context.read<SettingsProvider>();
              final setName =
                  settings.sets
                      .where((s) => s.id == word.setId)
                      .map((s) => s.name)
                      .firstOrNull ??
                  '';
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      WordDetailScreen(word: word, setName: setName),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
