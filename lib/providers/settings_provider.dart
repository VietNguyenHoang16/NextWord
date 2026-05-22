import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/word_set.dart';
import '../services/word_api_service.dart';

class SettingsProvider extends ChangeNotifier {
  final WordApiService _api;

  List<WordSet> _sets = [];
  String _activeSetId = '';
  Timer? _setPollTimer;

  SettingsProvider(this._api);

  List<WordSet> get sets => List.unmodifiable(_sets);
  String get activeSetId => _activeSetId;

  WordSet? get activeSet {
    try {
      return _sets.firstWhere((s) => s.id == _activeSetId);
    } catch (_) {
      return _sets.isNotEmpty ? _sets.first : null;
    }
  }

  String get activeSetName => activeSet?.name ?? '';

  Future<void> init() async {
    try {
      _sets = await _api.fetchSets();
      if (_sets.isEmpty) {
        _sets = [await _api.createSet('Mặc định')];
      }
      _activeSetId = _sets.first.id;
    } catch (_) {
      _activeSetId = '';
    }
    notifyListeners();
  }

  void startSetPolling() {
    _setPollTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      syncSets();
    });
  }

  void stopSetPolling() {
    _setPollTimer?.cancel();
    _setPollTimer = null;
  }

  Future<void> syncSets() async {
    try {
      _sets = await _api.fetchSets();
      if (_activeSetId.isEmpty && _sets.isNotEmpty) {
        _activeSetId = _sets.first.id;
      } else if (_activeSetId.isNotEmpty &&
          !_sets.any((s) => s.id == _activeSetId) &&
          _sets.isNotEmpty) {
        _activeSetId = _sets.first.id;
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> createSet(String name) async {
    try {
      final newSet = await _api.createSet(name.trim());
      _sets.add(newSet);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> deleteSet(String id) async {
    final set = _sets.firstWhere((s) => s.id == id);
    if (set.isDefault) return;

    try {
      await _api.deleteSet(id);
      _sets.removeWhere((s) => s.id == id);
      if (_activeSetId == id) {
        _activeSetId = _sets.isNotEmpty ? _sets.first.id : '';
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> switchActiveSet(String id) async {
    if (_activeSetId == id) return;
    _activeSetId = id;
    notifyListeners();
  }

  @override
  void dispose() {
    stopSetPolling();
    super.dispose();
  }
}
