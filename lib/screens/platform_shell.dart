import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'desktop_shell.dart';
import 'main_shell.dart';

class PlatformShell extends StatelessWidget {
  const PlatformShell({super.key});

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) return const DesktopShell();

    switch (defaultTargetPlatform) {
      case TargetPlatform.windows:
      case TargetPlatform.macOS:
      case TargetPlatform.linux:
        return const DesktopShell();
      case TargetPlatform.android:
      case TargetPlatform.iOS:
      case TargetPlatform.fuchsia:
        return const MainShell();
    }
  }
}
