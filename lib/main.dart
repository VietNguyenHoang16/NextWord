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
