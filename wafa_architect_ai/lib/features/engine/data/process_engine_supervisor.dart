import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../domain/engine_supervisor.dart';

/// How to spawn a resolved backend directory (see
/// [ProcessEngineSupervisor.resolveLaunchPlan]).
class EngineLaunchPlan {
  const EngineLaunchPlan({
    required this.executable,
    required this.args,
    required this.isBundled,
  });

  final String executable;
  final List<String> args;

  /// True for packaged `dist/server.js` launches, false for `tsx` source.
  final bool isBundled;
}

/// Spawns and supervises the local Node engine per `docs/FLUTTER_UI_SPEC.md` §5:
/// `/bin/zsh -l -c "exec npx tsx src/server.ts"` in the backend directory,
/// with the parent environment passed through (login shell resolves
/// homebrew/nvm PATH entries that GUI-launched apps lack).
///
/// `exec` replaces the subshell so teardown signals reach the Node process
/// directly instead of stranding a grandchild. Stdout/stderr are mirrored to
/// `~/Library/Logs/WafaArchitectAI/engine.log` and a bounded in-memory ring.
class ProcessEngineSupervisor implements EngineSupervisor {
  ProcessEngineSupervisor(
    this._healthCheck, {
    Map<String, String>? environment,
    String? homeDir,
    this._onUnexpectedExit,
    this._healthPollInterval = const Duration(milliseconds: 500),
    this._healthWaitTimeout = const Duration(seconds: 30),
  }) : _environment = environment ?? Platform.environment,
       _homeDir = homeDir ?? Platform.environment['HOME'];

  /// Environment variable overriding the backend directory (for packaged
  /// installs and tests).
  static const String backendDirEnvKey = 'WAFA_ENGINE_DIR';

  static const int _maxLogLines = 200;
  static const Duration _sigkillGrace = Duration(seconds: 2);

  final EngineHealthCheck _healthCheck;
  final Map<String, String> _environment;
  final String? _homeDir;
  final void Function(int exitCode)? _onUnexpectedExit;
  final Duration _healthPollInterval;
  final Duration _healthWaitTimeout;

  Process? _process;
  StreamSubscription<String>? _stdoutSub;
  StreamSubscription<String>? _stderrSub;
  IOSink? _logSink;
  bool _stopping = false;
  Future<EngineSupervisorState>? _ensureInFlight;
  final List<String> _logLines = [];

  /// True while a child spawned by [ensureRunning] is still believed alive.
  bool get isSpawnedProcessRunning => _process != null;

  /// Resolved log file path (created lazily on first spawn).
  @override
  String get logFilePath {
    final home = _homeDir;
    if (home != null && home.isNotEmpty) {
      return '$home/Library/Logs/WafaArchitectAI/engine.log';
    }
    return '${Directory.systemTemp.path}/wafa-engine.log';
  }

  /// A directory counts as a backend checkout when it is either a source
  /// checkout (`src/server.ts` + manifest, run via `tsx`) or a packaged
  /// engine (`dist/server.js`, run via Node — see `scripts/bundle_engine.sh`).
  static bool isBackendDir(String dir) {
    final isBundled = File('$dir/dist/server.js').existsSync();
    final isSource = File('$dir/src/server.ts').existsSync() &&
        File('$dir/package.json').existsSync();
    return isBundled || isSource;
  }

  /// Picks how to launch a resolved backend directory:
  /// bundled engine (`node` binary shipped in the dir, else a system Node)
  /// running `dist/server.js`, or source checkout via login-shell `tsx`.
  static EngineLaunchPlan resolveLaunchPlan(
    String dir, {
    Map<String, String> environment = const {},
    String? homeDir,
  }) {
    if (File('$dir/dist/server.js').existsSync()) {
      final bundledNode = File('$dir/node');
      if (bundledNode.existsSync()) {
        return EngineLaunchPlan(
          executable: bundledNode.path,
          args: const ['dist/server.js'],
          isBundled: true,
        );
      }
      final env = environment.isEmpty ? Platform.environment : environment;
      final home = homeDir ?? env['HOME'];
      final systemNodes = [
        '/opt/homebrew/bin/node',
        '/usr/local/bin/node',
        if (home != null)
          '$home/.local/share/mise/installs/node/latest/bin/node',
      ];
      for (final candidate in systemNodes) {
        if (File(candidate).existsSync()) {
          return EngineLaunchPlan(
            executable: candidate,
            args: const ['dist/server.js'],
            isBundled: true,
          );
        }
      }
      return const EngineLaunchPlan(
        executable: 'node',
        args: ['dist/server.js'],
        isBundled: true,
      );
    }
    return const EngineLaunchPlan(
      executable: '/bin/zsh',
      args: ['-l', '-c', 'exec npx tsx src/server.ts'],
      isBundled: false,
    );
  }

  /// Resolves the backend working directory, in order:
  /// 1. `$WAFA_ENGINE_DIR`
  /// 2. `~/Developer/Company/wafa-architect-ai` (development checkout)
  /// 3. `<App>.app/Contents/Resources/engine` (future bundled layout)
  ///
  /// Returns null when no candidate is a valid backend directory.
  static String? resolveBackendDir({
    Map<String, String> environment = const {},
    String? homeDir,
  }) {
    final env = environment.isEmpty ? Platform.environment : environment;
    final home = homeDir ?? env['HOME'];
    final candidates = <String>[];

    final override = env[backendDirEnvKey]?.trim();
    if (override != null && override.isNotEmpty) {
      candidates.add(_expandHome(override, home));
    }
    if (home != null && home.isNotEmpty) {
      candidates.add('$home/Developer/Company/wafa-architect-ai');
    }
    final exeDir = File(Platform.resolvedExecutable).parent.path;
    candidates.add('$exeDir/../Resources/engine');

    for (final candidate in candidates) {
      if (isBackendDir(candidate)) return candidate;
    }
    return null;
  }

  static String _expandHome(String path, String? home) {
    if (path == '~' && home != null) return home;
    if (path.startsWith('~/') && home != null) {
      return '$home/${path.substring(2)}';
    }
    return path;
  }

  /// Ensures PATH still resolves homebrew/nvm tooling even when the parent
  /// environment is minimal (GUI launch).
  static String augmentedPath(Map<String, String> env) {
    final parts = <String>[];
    void add(String? value) {
      if (value == null) return;
      for (final entry in value.split(':')) {
        final trimmed = entry.trim();
        if (trimmed.isNotEmpty && !parts.contains(trimmed)) {
          parts.add(trimmed);
        }
      }
    }

    add(env['PATH']);
    add('/opt/homebrew/bin');
    add('/usr/local/bin');
    final nvmDir = env['NVM_DIR'];
    if (nvmDir != null && nvmDir.isNotEmpty) add('$nvmDir/bin');
    return parts.join(':');
  }

  @override
  Future<EngineSupervisorState> ensureRunning() {
    final inFlight = _ensureInFlight;
    if (inFlight != null) return inFlight;
    final future = _ensureRunning();
    _ensureInFlight = future;
    return future.whenComplete(() => _ensureInFlight = null);
  }

  Future<EngineSupervisorState> _ensureRunning() async {
    final existing = _process;
    if (existing != null) {
      return EngineSupervisorRunning(
        backendDir: existingWorkingDir(existing),
        pid: existing.pid,
      );
    }

    if (await _isHealthy()) {
      final dir = resolveBackendDir(environment: _environment, homeDir: _homeDir);
      return EngineSupervisorRunning(
        backendDir: dir ?? '',
        adoptedExisting: true,
      );
    }

    final backendDir = resolveBackendDir(
      environment: _environment,
      homeDir: _homeDir,
    );
    if (backendDir == null) {
      return EngineSupervisorFailed(
        message:
            'Backend not found. Set $backendDirEnvKey to the '
            'wafa-architect-ai checkout, or start the engine manually '
            'on port 3333.',
        logPath: logFilePath,
      );
    }

    _stopping = false;
    try {
      await _openLogSink();
      final plan = resolveLaunchPlan(
        backendDir,
        environment: _environment,
        homeDir: _homeDir,
      );
      _appendLog(
        '[wafa-supervisor] launch (${plan.isBundled ? 'bundled' : 'source'}) '
        '${plan.executable} ${plan.args.join(' ')} cwd=$backendDir',
      );
      final process = await Process.start(
        plan.executable,
        plan.args,
        workingDirectory: backendDir,
        environment: {..._environment, 'PATH': augmentedPath(_environment)},
        includeParentEnvironment: false,
      );
      _process = process;
      _spawnedDir = backendDir;
      _attachLogStreams(process);
      unawaited(
        process.exitCode.then((code) {
          if (identical(_process, process)) {
            _process = null;
            _spawnedDir = null;
          }
          if (!_stopping) _onUnexpectedExit?.call(code);
        }),
      );
    } catch (error) {
      return EngineSupervisorFailed(
        message: 'Failed to spawn engine: $error',
        backendDir: backendDir,
        logPath: logFilePath,
      );
    }

    final deadline = DateTime.now().add(_healthWaitTimeout);
    while (DateTime.now().isBefore(deadline)) {
      if (_process == null) {
        return EngineSupervisorFailed(
          message:
              'Engine exited during startup. Last log: '
              '${_logLines.isEmpty ? '(no output)' : _logLines.last}',
          backendDir: backendDir,
          logPath: logFilePath,
        );
      }
      if (await _isHealthy()) {
        return EngineSupervisorRunning(
          backendDir: backendDir,
          pid: _process?.pid,
        );
      }
      await Future<void>.delayed(_healthPollInterval);
    }

    await stop();
    return EngineSupervisorFailed(
      message:
          'Engine did not become healthy within '
          '${_healthWaitTimeout.inSeconds}s. See log: $logFilePath',
      backendDir: backendDir,
      logPath: logFilePath,
    );
  }

  /// Working directory of a spawned child is not retained by [Process];
  /// the supervisor tracks the resolved dir alongside the pid instead.
  String existingWorkingDir(Process process) => _spawnedDir ?? '';

  String? _spawnedDir;

  @override
  Future<void> stop() async {
    final process = _process;
    _process = null;
    _stopping = true;
    _spawnedDir = null;
    await _stdoutSub?.cancel();
    await _stderrSub?.cancel();
    _stdoutSub = null;
    _stderrSub = null;
    if (process != null) {
      process.kill(ProcessSignal.sigterm);
      await process.exitCode.timeout(
        _sigkillGrace,
        onTimeout: () {
          process.kill(ProcessSignal.sigkill);
          return process.exitCode;
        },
      );
    }
    await _logSink?.close();
    _logSink = null;
    _stopping = false;
  }

  @override
  List<String> recentLogLines() => List.unmodifiable(_logLines);

  Future<bool> _isHealthy() async {
    try {
      return await _healthCheck();
    } catch (_) {
      return false;
    }
  }

  Future<void> _openLogSink() async {
    final file = File(logFilePath);
    await file.parent.create(recursive: true);
    _logSink ??= file.openWrite(mode: FileMode.append);
  }

  void _attachLogStreams(Process process) {
    Stream<String> lines(Stream<List<int>> stream) =>
        stream.transform(utf8.decoder).transform(const LineSplitter());
    _stdoutSub = lines(process.stdout).listen(
      _appendLog,
      onError: (_) {},
    );
    _stderrSub = lines(process.stderr).listen(
      _appendLog,
      onError: (_) {},
    );
  }

  void _appendLog(String line) {
    _logLines.add(line);
    if (_logLines.length > _maxLogLines) {
      _logLines.removeRange(0, _logLines.length - _maxLogLines);
    }
    _logSink?.writeln(line);
  }
}
