import 'package:flutter/services.dart';
import '../models/word_model.dart';
import '../services/dictionary_service.dart';
import '../services/word_api_service.dart';
import '../providers/settings_provider.dart';

class OverlayChannel {
  static const _channel = MethodChannel('com.nextword/overlay');
  static OverlayChannel? _instance;

  final DictionaryService _dictionary;
  final WordApiService _api;
  SettingsProvider? _settings;
  void Function()? onWordSaved;

  OverlayChannel._(this._dictionary, this._api) {
    _channel.setMethodCallHandler(_handleMethodCall);
  }

  static void init(DictionaryService dictionary, WordApiService api) {
    _instance = OverlayChannel._(dictionary, api);
  }

  void bindSettings(SettingsProvider settings) {
    _settings = settings;
  }

  static OverlayChannel get instance => _instance!;

  Future<bool> startService() async {
    try {
      return await _channel.invokeMethod<bool>('startService') ?? false;
    } catch (e) {
      return false;
    }
  }

  Future<void> stopService() async {
    try {
      await _channel.invokeMethod('stopService');
    } catch (_) {}
  }

  Future<bool> checkOverlayPermission() async {
    try {
      return await _channel.invokeMethod<bool>('checkOverlayPermission') ??
          false;
    } catch (e) {
      return false;
    }
  }

  Future<bool> requestOverlayPermission() async {
    try {
      return await _channel.invokeMethod<bool>('requestOverlayPermission') ??
          false;
    } catch (e) {
      return false;
    }
  }

  Future<bool> isServiceRunning() async {
    try {
      return await _channel.invokeMethod<bool>('isServiceRunning') ?? false;
    } catch (e) {
      return false;
    }
  }

  Future<dynamic> _handleMethodCall(MethodCall call) async {
    switch (call.method) {
      case 'lookupWord':
        return _lookupWord(call.arguments as String);
      case 'getHistory':
        return _getHistory();
      default:
        throw MissingPluginException();
    }
  }

  Future<Map<String, dynamic>> _lookupWord(String word) async {
    try {
      final wordModel = await _dictionary.lookupWord(word);
      final activeSetId = _settings?.activeSetId ?? '';
      final wordWithSet = wordModel.copyWith(setId: activeSetId);
      await _api.saveWord(wordWithSet);
      onWordSaved?.call();
      return wordWithSet.toResultMap();
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      return WordModel.toErrorResult(word, msg);
    }
  }

  List<Map<String, dynamic>> _getHistory() {
    final activeSetId = _settings?.activeSetId ?? '';
    if (activeSetId.isEmpty) return [];
    return [];
  }
}
