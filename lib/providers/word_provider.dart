import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/word_model.dart';
import '../services/word_api_service.dart';
import 'settings_provider.dart';

class WordProvider extends ChangeNotifier {
  final WordApiService _api;
  final SettingsProvider _settings;
  List<WordModel> _words = [];
  Timer? _pollTimer;
  bool _isPolling = false;
  bool _skipNextPoll = false;

  static const pollInterval = Duration(seconds: 5);

  WordProvider(this._api, this._settings) {
    _settings.addListener(_onActiveSetChanged);
  }

  List<WordModel> get words => List.unmodifiable(_words);
  int get wordCount => _words.length;
  String get activeSetId => _settings.activeSetId;

  void startPolling() {
    if (_isPolling) return;
    _isPolling = true;
    _loadWords();
    _pollTimer = Timer.periodic(pollInterval, (_) {
      if (_skipNextPoll) {
        _skipNextPoll = false;
        return;
      }
      _loadWords();
    });
  }

  void stopPolling() {
    _isPolling = false;
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> _loadWords() async {
    if (_settings.activeSetId.isEmpty) return;
    try {
      _words = await _api.fetchWords(_settings.activeSetId);
      notifyListeners();
    } catch (_) {}
  }

  void _onActiveSetChanged() => _loadWords();

  Future<void> addWord(WordModel word) async {
    final setId = word.setId.isNotEmpty ? word.setId : _settings.activeSetId;
    final wordWithSet = word.copyWith(setId: setId);
    await _api.saveWord(wordWithSet);
    _skipNextPoll = true;
    await _loadWords();
  }

  Future<void> deleteWord(String id) async {
    await _api.deleteWord(id, _settings.activeSetId);
    _skipNextPoll = true;
    await _loadWords();
  }

  Future<void> refresh() => _loadWords();

  @override
  void dispose() {
    stopPolling();
    _settings.removeListener(_onActiveSetChanged);
    super.dispose();
  }
}
