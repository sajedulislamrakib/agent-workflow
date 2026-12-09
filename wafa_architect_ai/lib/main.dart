import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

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
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: const Color(0xFF121418),
      ),
      home: const Scaffold(
        body: Center(
          child: Text('Wafa Architect AI — Phase 1 Initialized'),
        ),
      ),
    );
  }
}
