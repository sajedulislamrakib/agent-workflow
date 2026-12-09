import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/window_manager.dart';

import 'core/constants/layout_limits.dart';
import 'core/theme/wafa_theme.dart';
import 'features/shell/application/layout_controller.dart';
import 'features/shell/application/theme_controller.dart';
import 'features/shell/presentation/wafa_shell_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();

  if (!kIsWeb && Platform.isMacOS) {
    final window = WindowManager.instance.getCurrent();
    if (window != null) {
      window.minimumSize = const Size(
        LayoutLimits.minWindowWidth,
        LayoutLimits.minWindowHeight,
      ).toNative();
      window.setSize(const Size(1440, 900).toNative(), false);
      window.center();
      window.title = 'Wafa Architect AI';
      window.titleBarStyle = TitleBarStyle.hidden;
      window.isWindowControlButtonsVisible = true;
      window.setContentUnderTitleBar(true);
      window.show();
      window.focus();
    }
  }

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const WafaArchitectApp(),
    ),
  );
}

class WafaArchitectApp extends ConsumerWidget {
  const WafaArchitectApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeControllerProvider);
    return MaterialApp(
      title: 'Wafa Architect AI',
      debugShowCheckedModeBanner: false,
      theme: buildWafaLightTheme(),
      darkTheme: buildWafaDarkTheme(),
      themeMode: themeMode,
      home: const WafaShellScreen(),
    );
  }
}
