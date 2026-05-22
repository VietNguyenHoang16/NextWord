import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/word_model.dart';
import '../providers/word_provider.dart';
import '../services/overlay_channel.dart';
import 'word_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isServiceRunning = false;
  bool _hasOverlayPermission = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _checkState();
  }

  Future<void> _checkState() async {
    final hasPermission = await OverlayChannel.instance
        .checkOverlayPermission();
    final isRunning = await OverlayChannel.instance.isServiceRunning();
    if (mounted) {
      setState(() {
        _hasOverlayPermission = hasPermission;
        _isServiceRunning = isRunning;
      });
    }
  }

  Future<void> _toggleOverlay() async {
    setState(() => _isLoading = true);

    if (!_hasOverlayPermission) {
      final granted = await OverlayChannel.instance.requestOverlayPermission();
      if (mounted) {
        setState(() => _hasOverlayPermission = granted);
        if (!granted) {
          _showPermissionDialog();
          setState(() => _isLoading = false);
          return;
        }
      }
    }

    if (_isServiceRunning) {
      await OverlayChannel.instance.stopService();
      if (mounted) setState(() => _isServiceRunning = false);
    } else {
      final success = await OverlayChannel.instance.startService();
      if (mounted) setState(() => _isServiceRunning = success);
    }

    if (mounted) setState(() => _isLoading = false);
  }

  void _showPermissionDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Permission Required'),
        content: const Text(
          'This app needs "Display over other apps" permission to show the word lookup bubble.\n\n'
          'Please go to:\n'
          'Settings → Apps → NextWord → Allow display over other apps',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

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
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        title: const Text(
          'NextWord',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          _buildStatusCard(),
          Expanded(child: _buildWordList()),
        ],
      ),
    );
  }

  Widget _buildStatusCard() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _isServiceRunning ? Colors.green : Colors.grey,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                _isServiceRunning ? 'Overlay Active' : 'Overlay Inactive',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              if (_isServiceRunning)
                const Text(
                  'Tap the + button',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _toggleOverlay,
              icon: Icon(_isServiceRunning ? Icons.stop : Icons.play_arrow),
              label: Text(
                _isServiceRunning ? 'Stop Overlay' : 'Start Overlay',
                style: const TextStyle(fontSize: 16),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _isServiceRunning
                    ? Colors.redAccent
                    : Theme.of(context).colorScheme.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWordList() {
    return Consumer<WordProvider>(
      builder: (context, provider, _) {
        if (provider.words.isEmpty) {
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
          itemCount: provider.words.length,
          itemBuilder: (context, index) {
            final word = provider.words[index];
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
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[500],
                          ),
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
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => WordDetailScreen(word: word),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }
}
