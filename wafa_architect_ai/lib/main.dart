import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

import 'core/theme/wafa_theme.dart';
import 'core/widgets/widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  if (!kIsWeb && Platform.isMacOS) {
    final window = WindowManager.instance.getCurrent();
    if (window != null) {
      window.minimumSize = const Size(1200, 800).toNative();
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

  runApp(const ProviderScope(child: WafaArchitectApp()));
}

class WafaArchitectApp extends StatelessWidget {
  const WafaArchitectApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wafa Architect AI',
      debugShowCheckedModeBanner: false,
      theme: buildWafaTheme(),
      home: const _ThemePreviewPlaceholder(),
    );
  }
}

class _ThemePreviewPlaceholder extends StatelessWidget {
  const _ThemePreviewPlaceholder();

  @override
  Widget build(BuildContext context) {
    final typo = context.wafaType;
    final metrics = context.wafaMetrics;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const WafaAvatarMark(),
            SizedBox(height: metrics.sp12),
            Text('Wafa Architect AI', style: typo.title),
            SizedBox(height: metrics.sp8),
            const WafaStatusPill(
              connected: true,
              label: 'Connected to Local Engine • localhost:3333',
            ),
          ],
        ),
      ),
    );
  }
}
