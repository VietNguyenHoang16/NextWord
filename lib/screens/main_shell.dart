import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/word_provider.dart';
import '../providers/settings_provider.dart';
import '../services/overlay_channel.dart';
import '../widgets/overlay_status_card.dart';
import '../widgets/word_list_widget.dart';
import 'set_management_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final wp = context.read<WordProvider>();
    if (state == AppLifecycleState.resumed) {
      wp.startPolling();
    } else if (state == AppLifecycleState.paused) {
      wp.stopPolling();
    } else if (state == AppLifecycleState.detached) {
      wp.stopPolling();
      _autoStopOverlayIfRunning();
    }
  }

  Future<void> _autoStopOverlayIfRunning() async {
    final isRunning = await OverlayChannel.instance.isServiceRunning();
    if (isRunning) {
      await OverlayChannel.instance.stopService();
    }
  }

  void _showSettingsSheet() {
    final settings = context.read<SettingsProvider>();

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Cài đặt',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              const Text(
                'Bộ từ đang chọn',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[300]!),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: settings.activeSetId,
                    isExpanded: true,
                    items: settings.sets.map((set) {
                      return DropdownMenuItem(
                        value: set.id,
                        child: Text(set.name, overflow: TextOverflow.ellipsis),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        settings.switchActiveSet(value);
                        Navigator.pop(ctx);
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  void _copyAllWords() {
    final words = context.read<WordProvider>().words;
    if (words.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Không có từ nào để copy')));
      return;
    }
    final text = words.map((w) => w.word).join(',');
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Đã copy ${words.length} từ')));
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final wordProvider = context.watch<WordProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        title: Text(
          settings.activeSetName.isNotEmpty
              ? 'NextWord - ${settings.activeSetName}'
              : 'NextWord',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (_currentIndex == 0)
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Làm mới danh sách từ',
              onPressed: () => context.read<WordProvider>().refresh(),
            ),
          if (_currentIndex == 0)
            IconButton(
              icon: const Icon(Icons.copy_outlined),
              tooltip: 'Copy tất cả từ',
              onPressed: _copyAllWords,
            ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: _showSettingsSheet,
          ),
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          Column(
            children: [
              const OverlayStatusCard(),
              Expanded(child: WordListWidget(words: wordProvider.words)),
            ],
          ),
          const SetManagementScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        backgroundColor: Colors.white,
        elevation: 2,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.book_outlined),
            selectedIcon: Icon(Icons.book),
            label: 'Danh sách từ',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder),
            label: 'Bộ từ',
          ),
        ],
      ),
    );
  }
}
