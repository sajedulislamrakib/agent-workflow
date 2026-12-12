import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shell/application/layout_controller.dart';
import '../data/process_engine_supervisor.dart';
import '../domain/engine_supervisor.dart';
import 'engine_controller.dart';

/// SharedPreferences key for "auto-start the engine on launch".
/// Reuses the legacy auto-spawn key so existing preferences migrate.
const String kAutoStartEnginePrefsKey = 'wafa_architect_auto_spawn_v1';

/// Provides the concrete [EngineSupervisor]. Tests override this provider
/// with a fake; production spawns the backend via a login shell.
final engineSupervisorProvider = Provider<EngineSupervisor>((ref) {
  return ProcessEngineSupervisor(() async {
    final repo = ref.read(agentRepositoryProvider);
    final result = await repo.checkHealth();
    return result.fold((_) => false, (info) => info.isOnline);
  },
    onUnexpectedExit: (code) {
      try {
        ref
            .read(engineSupervisorControllerProvider.notifier)
            .handleUnexpectedExit(code);
      } catch (_) {
        // Container already disposed (app quit): nothing left to update.
      }
    },
  );
});

final engineSupervisorControllerProvider =
    NotifierProvider<EngineSupervisorController, EngineSupervisorState>(
      EngineSupervisorController.new,
    );

/// Single owner of engine-supervision state. Mirrors results into
/// [EngineController] so the title-bar health pill reflects spawns/exits,
/// and tears the child process down on app termination (`detached`).
class EngineSupervisorController extends Notifier<EngineSupervisorState>
    with WidgetsBindingObserver {
  @override
  EngineSupervisorState build() {
    final supervisor = ref.watch(engineSupervisorProvider);
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(() {
      WidgetsBinding.instance.removeObserver(this);
      unawaited(supervisor.stop());
    });
    return const EngineSupervisorStopped();
  }

  EngineSupervisor get _supervisor => ref.read(engineSupervisorProvider);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.detached) {
      unawaited(_supervisor.stop());
    }
  }

  /// Called by the process supervisor when the owned child exits on its own.
  void handleUnexpectedExit(int exitCode) {
    final current = state;
    if (current is EngineSupervisorRunning && !current.adoptedExisting) {
      state = EngineSupervisorFailed(
        message: 'Engine exited unexpectedly (code $exitCode).',
        backendDir: current.backendDir,
      );
      unawaited(ref.read(engineControllerProvider.notifier).checkNow());
    }
  }

  /// Starts (or adopts) the engine, then refreshes the shared health state.
  Future<void> startEngine() async {
    final current = state;
    if (current is EngineSupervisorStarting ||
        current is EngineSupervisorRunning) {
      return;
    }
    state = EngineSupervisorStarting(
      backendDir: ProcessEngineSupervisor.resolveBackendDir() ?? '',
    );
    final result = await _supervisor.ensureRunning();
    if (ref.mounted) state = result;
    await ref.read(engineControllerProvider.notifier).checkNow();
  }

  /// Stops the owned child (adopted engines are left running) and refreshes
  /// the shared health state.
  Future<void> stopEngine() async {
    await _supervisor.stop();
    if (ref.mounted) state = const EngineSupervisorStopped();
    await ref.read(engineControllerProvider.notifier).checkNow();
  }

  /// Launches the engine when the persisted auto-start preference is on.
  /// Invoked once from `main()` (not from widget tests, which pump the shell
  /// under a plain ProviderScope and must never spawn real processes).
  bool autoStartIfEnabled() {
    final prefs = ref.read(sharedPreferencesProvider);
    final enabled = prefs?.getBool(kAutoStartEnginePrefsKey) ?? true;
    if (!enabled) return false;
    unawaited(startEngine());
    return true;
  }

  /// Recent engine log lines for the Settings diagnostics viewer.
  List<String> recentLogLines() => _supervisor.recentLogLines();

  /// Engine log file path, when the supervisor provides one.
  String? get logFilePath => _supervisor.logFilePath;
}
