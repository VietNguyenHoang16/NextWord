import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/word_model.dart';
import '../models/word_set.dart';
import '../providers/settings_provider.dart';
import '../providers/word_provider.dart';
import '../services/dictionary_service.dart';

class DesktopShell extends StatefulWidget {
  const DesktopShell({super.key});

  @override
  State<DesktopShell> createState() => _DesktopShellState();
}

class _DesktopShellState extends State<DesktopShell> {
  final _searchController = TextEditingController();
  final _lookupController = TextEditingController();
  final _dictionary = const DictionaryService();
  int _pageIndex = 0;
  String _query = '';
  bool _isLookingUp = false;
  WordModel? _selectedWord;

  @override
  void dispose() {
    _searchController.dispose();
    _lookupController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    await context.read<SettingsProvider>().syncSets();
    await context.read<WordProvider>().refresh();
  }

  Future<void> _lookupAndSave() async {
    final text = _lookupController.text.trim();
    if (text.isEmpty || _isLookingUp) return;

    final provider = context.read<WordProvider>();
    setState(() => _isLookingUp = true);
    try {
      final word = await _dictionary.lookupWord(text);
      if (!mounted) return;
      await provider.addWord(word);
      final saved = provider.words.firstWhere(
        (item) => item.word.toLowerCase() == word.word.toLowerCase(),
      );
      setState(() {
        _selectedWord = saved;
        _lookupController.clear();
      });
      _showSnack('Đã lưu "${saved.word}"');
    } catch (e) {
      _showSnack(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLookingUp = false);
    }
  }

  void _copyAllWords() {
    final words = context.read<WordProvider>().words;
    if (words.isEmpty) {
      _showSnack('Không có từ nào để copy');
      return;
    }

    Clipboard.setData(ClipboardData(text: words.map((w) => w.word).join(',')));
    _showSnack('Đã copy ${words.length} từ');
  }

  Future<void> _deleteWord(WordModel word) async {
    await context.read<WordProvider>().deleteWord(word.id);
    if (mounted && _selectedWord?.id == word.id) {
      setState(() => _selectedWord = null);
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  List<WordModel> _filteredWords(List<WordModel> words) {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return words;
    return words.where((word) {
      final haystack = [
        word.word,
        word.phonetic,
        ...word.definitions,
        ...word.examples,
      ].join(' ').toLowerCase();
      return haystack.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final provider = context.watch<WordProvider>();
    final words = provider.words;
    final filteredWords = _filteredWords(words);

    final selected = _selectedWord == null
        ? null
        : words.where((word) => word.id == _selectedWord!.id).firstOrNull;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      body: Row(
        children: [
          _Sidebar(
            pageIndex: _pageIndex,
            activeSetName: settings.activeSetName,
            wordCount: words.length,
            sets: settings.sets,
            activeSetId: settings.activeSetId,
            onPageChanged: (index) => setState(() => _pageIndex = index),
            onSetChanged: (id) => settings.switchActiveSet(id),
          ),
          Expanded(
            child: Column(
              children: [
                _TopBar(
                  title: _pageIndex == 0 ? 'Từ vựng' : 'Bộ từ',
                  subtitle: settings.activeSetName.isEmpty
                      ? 'NextWord desktop'
                      : 'Đang học: ${settings.activeSetName}',
                  onRefresh: _refresh,
                  onCopy: _pageIndex == 0 ? _copyAllWords : null,
                ),
                Expanded(
                  child: _pageIndex == 0
                      ? _WordsDesk(
                          words: filteredWords,
                          totalCount: words.length,
                          searchController: _searchController,
                          lookupController: _lookupController,
                          isLookingUp: _isLookingUp,
                          selectedWord: selected,
                          onSearchChanged: (value) =>
                              setState(() => _query = value),
                          onLookup: _lookupAndSave,
                          onSelectWord: (word) =>
                              setState(() => _selectedWord = word),
                          onDeleteWord: _deleteWord,
                        )
                      : const _SetsDesk(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  final int pageIndex;
  final String activeSetName;
  final int wordCount;
  final List<WordSet> sets;
  final String activeSetId;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<String> onSetChanged;

  const _Sidebar({
    required this.pageIndex,
    required this.activeSetName,
    required this.wordCount,
    required this.sets,
    required this.activeSetId,
    required this.onPageChanged,
    required this.onSetChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 260,
      color: const Color(0xFF18202A),
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFF60C2A4),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.auto_stories, color: Colors.white),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'NextWord',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'Bộ từ đang chọn',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.55)),
          ),
          const SizedBox(height: 8),
          Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
              borderRadius: BorderRadius.circular(8),
              color: Colors.white.withValues(alpha: 0.06),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: activeSetId.isEmpty ? null : activeSetId,
                dropdownColor: const Color(0xFF223041),
                iconEnabledColor: Colors.white70,
                isExpanded: true,
                style: const TextStyle(color: Colors.white),
                items: sets
                    .map(
                      (set) => DropdownMenuItem(
                        value: set.id,
                        child: Text(set.name, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (id) {
                  if (id != null) onSetChanged(id);
                },
              ),
            ),
          ),
          const SizedBox(height: 20),
          _SidebarStat(
            label: activeSetName.isEmpty ? 'Từ đã lưu' : activeSetName,
            value: wordCount.toString(),
          ),
          const SizedBox(height: 24),
          _NavButton(
            icon: Icons.menu_book_outlined,
            selectedIcon: Icons.menu_book,
            label: 'Danh sách từ',
            selected: pageIndex == 0,
            onTap: () => onPageChanged(0),
          ),
          const SizedBox(height: 8),
          _NavButton(
            icon: Icons.folder_outlined,
            selectedIcon: Icons.folder,
            label: 'Quản lý bộ từ',
            selected: pageIndex == 1,
            onTap: () => onPageChanged(1),
          ),
          const Spacer(),
          Text(
            'Chế độ desktop',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.45),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarStat extends StatelessWidget {
  final String label;
  final String value;

  const _SidebarStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF233044),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.insights, color: Color(0xFF60C2A4), size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavButton({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Material(
        color: selected ? const Color(0xFF60C2A4) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: SizedBox(
            height: 46,
            child: Row(
              children: [
                const SizedBox(width: 12),
                Icon(
                  selected ? selectedIcon : icon,
                  color: selected ? const Color(0xFF10231E) : Colors.white70,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: selected
                          ? const Color(0xFF10231E)
                          : Colors.white70,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onRefresh;
  final VoidCallback? onCopy;

  const _TopBar({
    required this.title,
    required this.subtitle,
    required this.onRefresh,
    this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 78,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF18202A),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(color: Color(0xFF64748B)),
                ),
              ],
            ),
          ),
          Tooltip(
            message: 'Làm mới',
            child: IconButton.outlined(
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh),
            ),
          ),
          if (onCopy != null) ...[
            const SizedBox(width: 8),
            Tooltip(
              message: 'Copy tất cả từ',
              child: IconButton.outlined(
                onPressed: onCopy,
                icon: const Icon(Icons.copy_outlined),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _WordsDesk extends StatelessWidget {
  final List<WordModel> words;
  final int totalCount;
  final TextEditingController searchController;
  final TextEditingController lookupController;
  final bool isLookingUp;
  final WordModel? selectedWord;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onLookup;
  final ValueChanged<WordModel> onSelectWord;
  final ValueChanged<WordModel> onDeleteWord;

  const _WordsDesk({
    required this.words,
    required this.totalCount,
    required this.searchController,
    required this.lookupController,
    required this.isLookingUp,
    required this.selectedWord,
    required this.onSearchChanged,
    required this.onLookup,
    required this.onSelectWord,
    required this.onDeleteWord,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: searchController,
                  onChanged: onSearchChanged,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Tìm từ, nghĩa, phiên âm...',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: lookupController,
                  onSubmitted: (_) => onLookup(),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.add_circle_outline),
                    hintText: 'Nhập từ mới để tra và lưu',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                height: 48,
                child: FilledButton.icon(
                  onPressed: isLookingUp ? null : onLookup,
                  icon: isLookingUp
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.bolt),
                  label: const Text('Lưu từ'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: _WordTable(
                    words: words,
                    totalCount: totalCount,
                    selectedWord: selectedWord,
                    onSelectWord: onSelectWord,
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  flex: 4,
                  child: _WordDetailPane(
                    word: selectedWord,
                    onDelete: selectedWord == null
                        ? null
                        : () => onDeleteWord(selectedWord!),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WordTable extends StatelessWidget {
  final List<WordModel> words;
  final int totalCount;
  final WordModel? selectedWord;
  final ValueChanged<WordModel> onSelectWord;

  const _WordTable({
    required this.words,
    required this.totalCount,
    required this.selectedWord,
    required this.onSelectWord,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _paneDecoration(),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
            child: Row(
              children: [
                const Text(
                  'Thư viện từ',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                Text(
                  '${words.length}/$totalCount',
                  style: const TextStyle(color: Color(0xFF64748B)),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: words.isEmpty
                ? const _EmptyState()
                : ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: words.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final word = words[index];
                      return _WordRow(
                        word: word,
                        selected: word.id == selectedWord?.id,
                        onTap: () => onSelectWord(word),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _WordRow extends StatelessWidget {
  final WordModel word;
  final bool selected;
  final VoidCallback onTap;

  const _WordRow({
    required this.word,
    required this.selected,
    required this.onTap,
  });

  String get _primaryMeaning {
    if (word.definitions.isEmpty) return '';
    if (word.definitions.length == 1) return word.definitions.first;
    final first = word.definitions.first;
    if (first.contains('Danh') ||
        first.contains('Động') ||
        first.contains('Tính') ||
        first.contains(',')) {
      return word.definitions[1];
    }
    return first;
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFE5F6F0) : Colors.white,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          height: 74,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected
                  ? const Color(0xFF60C2A4)
                  : const Color(0xFFE2E8F0),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      word.word,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF18202A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _primaryMeaning,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
              if (word.phonetic.isNotEmpty)
                Text(
                  word.phonetic,
                  style: const TextStyle(color: Color(0xFF64748B)),
                ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
            ],
          ),
        ),
      ),
    );
  }
}

class _WordDetailPane extends StatelessWidget {
  final WordModel? word;
  final VoidCallback? onDelete;

  const _WordDetailPane({required this.word, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final item = word;
    return Container(
      decoration: _paneDecoration(),
      child: item == null
          ? const Center(
              child: Text(
                'Chọn một từ để xem chi tiết',
                style: TextStyle(color: Color(0xFF64748B)),
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.word,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF18202A),
                          ),
                        ),
                      ),
                      Tooltip(
                        message: 'Xóa từ',
                        child: IconButton.outlined(
                          onPressed: onDelete,
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ),
                    ],
                  ),
                  if (item.phonetic.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      item.phonetic,
                      style: const TextStyle(
                        fontSize: 16,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  const Text(
                    'Nghĩa',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  ...item.definitions.map(
                    (definition) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        definition,
                        style: const TextStyle(fontSize: 16, height: 1.45),
                      ),
                    ),
                  ),
                  if (item.examples.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    const Text(
                      'Ghi chú từ điển',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.separated(
                        itemCount: item.examples.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 8),
                        itemBuilder: (context, index) => Text(
                          item.examples[index],
                          style: const TextStyle(
                            color: Color(0xFF475569),
                            height: 1.4,
                          ),
                        ),
                      ),
                    ),
                  ] else
                    const Spacer(),
                  Text(
                    'Lưu lúc ${DateFormat('HH:mm dd/MM/yyyy').format(item.savedAt)}',
                    style: const TextStyle(color: Color(0xFF94A3B8)),
                  ),
                ],
              ),
            ),
    );
  }
}

class _SetsDesk extends StatelessWidget {
  const _SetsDesk();

  void _createSet(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tạo bộ từ mới'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 30,
          decoration: const InputDecoration(
            hintText: 'Nhập tên bộ từ',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () {
              final name = controller.text.trim();
              if (name.isEmpty) return;
              context.read<SettingsProvider>().createSet(name);
              Navigator.pop(ctx);
            },
            child: const Text('Tạo'),
          ),
        ],
      ),
    );
  }

  void _deleteSet(BuildContext context, WordSet set) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa bộ từ'),
        content: Text('Xóa "${set.name}" và tất cả từ bên trong?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () {
              context.read<SettingsProvider>().deleteSet(set.id);
              Navigator.pop(ctx);
            },
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final dateFormat = DateFormat('dd/MM/yyyy');

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Container(
        decoration: _paneDecoration(),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
              child: Row(
                children: [
                  const Text(
                    'Quản lý bộ từ',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: () => _createSet(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Tạo bộ từ'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: settings.sets.isEmpty
                  ? const _EmptyState()
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: settings.sets.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final set = settings.sets[index];
                        final isActive = set.id == settings.activeSetId;
                        return Material(
                          color: isActive
                              ? const Color(0xFFE5F6F0)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () => settings.switchActiveSet(set.id),
                            child: Container(
                              height: 78,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isActive
                                      ? const Color(0xFF60C2A4)
                                      : const Color(0xFFE2E8F0),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    isActive
                                        ? Icons.folder
                                        : Icons.folder_outlined,
                                    color: isActive
                                        ? const Color(0xFF16876F)
                                        : const Color(0xFF64748B),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          set.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          'Tạo ${dateFormat.format(set.createdAt)}',
                                          style: const TextStyle(
                                            color: Color(0xFF64748B),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isActive)
                                    const Padding(
                                      padding: EdgeInsets.only(right: 8),
                                      child: Icon(
                                        Icons.check_circle,
                                        color: Color(0xFF16876F),
                                      ),
                                    ),
                                  if (!set.isDefault)
                                    Tooltip(
                                      message: 'Xóa bộ từ',
                                      child: IconButton(
                                        onPressed: () =>
                                            _deleteSet(context, set),
                                        icon: const Icon(Icons.delete_outline),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inbox_outlined, size: 54, color: Color(0xFF94A3B8)),
          SizedBox(height: 12),
          Text('Chưa có dữ liệu', style: TextStyle(color: Color(0xFF64748B))),
        ],
      ),
    );
  }
}

BoxDecoration _paneDecoration() {
  return BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(8),
    border: Border.all(color: const Color(0xFFE2E8F0)),
  );
}
