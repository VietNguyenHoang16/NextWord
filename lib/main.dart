import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/dictionary_service.dart';
import 'services/overlay_channel.dart';
import 'services/word_api_service.dart';
import 'providers/word_provider.dart';
import 'providers/settings_provider.dart';
import 'screens/platform_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final api = WordApiService.fromEnvironment();
  if (api == null) {
    runApp(const _NoApiApp());
    return;
  }

  final settings = SettingsProvider(api);
  await settings.init();

  final dictionary = const DictionaryService();
  OverlayChannel.init(dictionary, api);
  OverlayChannel.instance.bindSettings(settings);

  final wordProvider = WordProvider(api, settings);
  OverlayChannel.instance.onWordSaved = () => wordProvider.refresh();
  wordProvider.startPolling();
  settings.startSetPolling();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider.value(value: wordProvider),
      ],
      child: const NextWordApp(),
    ),
  );
}

class NextWordApp extends StatelessWidget {
  const NextWordApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NextWord',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF5B4FC4),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: const PlatformShell(),
    );
  }
}

class _NoApiApp extends StatelessWidget {
  const _NoApiApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFFF5F5F7),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off, size: 64, color: Colors.red),
                const SizedBox(height: 16),
                const Text(
                  'Không thể kết nối đến máy chủ',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Vui lòng cấu hình NEXTWORD_API_URL trong môi trường build.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
