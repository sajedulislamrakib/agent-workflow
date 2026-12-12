import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:window_manager/window_manager.dart';

import 'core/constants/layout_limits.dart';
import 'core/theme/wafa_theme.dart';
import 'features/auth/application/auth_controller.dart';
import 'features/auth/data/auth_config.dart';
import 'features/auth/data/auth_gate_probe.dart';
import 'features/auth/presentation/auth_gate.dart';
import 'features/engine/application/engine_supervisor_controller.dart';
import 'features/portal/presentation/portal_root.dart';
import 'features/shell/application/layout_controller.dart';
import 'features/shell/application/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();

  // Supabase Auth (optional at build time). Without --dart-define keys the
  // app runs in local open mode and the login gate resolves to open.
  AuthConfig.debugLogMissing();
  if (AuthConfig.isConfigured) {
    await Supabase.initialize(
      url: AuthConfig.supabaseUrl,
      publishableKey: AuthConfig.supabaseAnonKey,
    );
  }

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

  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  // Auto-start lives here (not in widget build) so widget tests pumping the
  // shell under a plain ProviderScope can never spawn real processes.
  if (!kIsWeb && Platform.isMacOS) {
    container.read(engineSupervisorControllerProvider.notifier).autoStartIfEnabled();
  }

  // Resolve the auth gate from the backend (REQUIRE_AUTH). Failure/unknown
  // means open mode, so local dev never blocks when the engine is offline.
  final gateEnabled = await probeAuthGateEnabled() ?? false;
  // Fire-and-forget state resolution; gate shows brief loading until done.
  unawaited(
    container
        .read(authControllerProvider.notifier)
        .resolveInitialState(authGateEnabled: gateEnabled),
  );

  runApp(
    UncontrolledProviderScope(
      container: container,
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
      home: const AuthGate(child: PortalRoot()),
    );
  }
}
