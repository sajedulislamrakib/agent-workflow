/// Lifecycle contract for the local Node engine (`http://localhost:3333`).
///
/// The Flutter shell supervises the backend process per
/// `docs/FLUTTER_UI_SPEC.md` §5: probe `/api/health`, spawn via a login shell
/// when offline, and SIGTERM the child on teardown so no orphan lingers.
/// Implementations live in `data/`; `presentation/` only sees [EngineSupervisorState].
library;

/// Probes engine health. Returns true only when `/api/health` reports online.
typedef EngineHealthCheck = Future<bool> Function();

/// Sealed lifecycle state of the supervised engine process.
sealed class EngineSupervisorState {
  const EngineSupervisorState();
}

/// Engine is not running under supervision (never started, or stopped by user).
final class EngineSupervisorStopped extends EngineSupervisorState {
  const EngineSupervisorStopped();
}

/// A spawn attempt is in flight (process launched, waiting for health).
final class EngineSupervisorStarting extends EngineSupervisorState {
  const EngineSupervisorStarting({required this.backendDir});

  /// Resolved backend working directory, or empty if not yet resolved.
  final String backendDir;
}

/// Engine reports healthy on the configured endpoint.
final class EngineSupervisorRunning extends EngineSupervisorState {
  const EngineSupervisorRunning({
    required this.backendDir,
    this.pid,
    this.adoptedExisting = false,
  });

  /// Backend working directory the engine was spawned from (or adopted from).
  final String backendDir;

  /// OS pid of the supervised child, or null when adopted (not our child).
  final int? pid;

  /// True when an already-running engine was adopted instead of spawned.
  /// Adopted processes are never killed by [EngineSupervisor.stop].
  final bool adoptedExisting;
}

/// Spawn/host failure with a human-readable reason and log pointer.
final class EngineSupervisorFailed extends EngineSupervisorState {
  const EngineSupervisorFailed({
    required this.message,
    this.backendDir,
    this.logPath,
  });

  final String message;
  final String? backendDir;
  final String? logPath;
}

/// Owns the local engine process lifecycle. Single-writer: [ensureRunning]
/// and [stop] are serialized by the implementation.
abstract interface class EngineSupervisor {
  /// Adopts a healthy engine, otherwise spawns one and waits for health.
  Future<EngineSupervisorState> ensureRunning();

  /// SIGTERM → SIGKILL (after 2s) the owned child. No-op when adopted/stopped.
  Future<void> stop();

  /// Most recent engine log lines (ring buffer, newest last), for diagnostics.
  List<String> recentLogLines();

  /// Engine log file path for support/diagnostics, or null when unsupported.
  String? get logFilePath;
}
