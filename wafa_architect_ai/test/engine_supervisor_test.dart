import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wafa_architect_ai/features/engine/application/engine_controller.dart';
import 'package:wafa_architect_ai/features/engine/application/engine_supervisor_controller.dart';
import 'package:wafa_architect_ai/features/engine/data/process_engine_supervisor.dart';
import 'package:wafa_architect_ai/features/engine/domain/engine_supervisor.dart';
import 'package:wafa_architect_ai/features/shell/application/layout_controller.dart';

import 'fakes/mock_agent_repository.dart';

/// In-memory [EngineSupervisor] with scriptable results — no real process.
class FakeEngineSupervisor implements EngineSupervisor {
  FakeEngineSupervisor({required this.nextState});

  EngineSupervisorState nextState;
  bool stopCalled = false;
  int ensureCalls = 0;

  @override
  Future<EngineSupervisorState> ensureRunning() async {
    ensureCalls++;
    return nextState;
  }

  @override
  Future<void> stop() async => stopCalled = true;

  @override
  List<String> recentLogLines() => const ['fake log line'];

  @override
  String? get logFilePath => '/tmp/fake-engine.log';
}

Directory _makeBackendDir(Directory parent) {
  final dir = Directory('${parent.path}/backend')
    ..createSync(recursive: true);
  Directory('${dir.path}/src').createSync();
  File('${dir.path}/src/server.ts').writeAsStringSync('// entry');
  File('${dir.path}/package.json').writeAsStringSync('{}');
  return dir;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('ProcessEngineSupervisor.resolveBackendDir', () {
    test('prefers WAFA_ENGINE_DIR override when valid', () {
      final parent = Directory.systemTemp.createTempSync('wafa_sup_test_');
      addTearDown(() => parent.deleteSync(recursive: true));
      final backend = _makeBackendDir(parent);

      final resolved = ProcessEngineSupervisor.resolveBackendDir(
        environment: {
          'HOME': parent.path,
          ProcessEngineSupervisor.backendDirEnvKey: backend.path,
        },
        homeDir: parent.path,
      );

      expect(resolved, backend.path);
    });

    test('returns null when no candidate is a valid backend', () {
      final parent = Directory.systemTemp.createTempSync('wafa_sup_test_');
      addTearDown(() => parent.deleteSync(recursive: true));

      final resolved = ProcessEngineSupervisor.resolveBackendDir(
        environment: {'HOME': parent.path},
        homeDir: parent.path,
      );

      expect(resolved, isNull);
    });

    test('augmentedPath keeps existing entries and adds tool paths', () {
      final path = ProcessEngineSupervisor.augmentedPath({
        'PATH': '/usr/bin:/bin',
        'NVM_DIR': '/home/dev/.nvm',
      });

      expect(path, contains('/usr/bin'));
      expect(path, contains('/opt/homebrew/bin'));
      expect(path, contains('/usr/local/bin'));
      expect(path, contains('/home/dev/.nvm/bin'));
    });
  });

  group('ProcessEngineSupervisor.resolveLaunchPlan', () {
    Directory makeBundled({bool withNode = true}) {
      final parent = Directory.systemTemp.createTempSync('wafa_sup_test_');
      addTearDown(() => parent.deleteSync(recursive: true));
      final dir = Directory('${parent.path}/engine')..createSync();
      Directory('${dir.path}/dist').createSync();
      File('${dir.path}/dist/server.js').writeAsStringSync('// bundled');
      if (withNode) File('${dir.path}/node').writeAsStringSync('fake-node');
      return dir;
    }

    test('bundled dir with shipped node launches dist via that node', () {
      final dir = makeBundled();
      expect(ProcessEngineSupervisor.isBackendDir(dir.path), isTrue);

      final plan = ProcessEngineSupervisor.resolveLaunchPlan(dir.path);

      expect(plan.isBundled, isTrue);
      expect(plan.executable, '${dir.path}/node');
      expect(plan.args, ['dist/server.js']);
    });

    test('bundled dir without shipped node falls back to a system node', () {
      final dir = makeBundled(withNode: false);

      final plan = ProcessEngineSupervisor.resolveLaunchPlan(dir.path);

      expect(plan.isBundled, isTrue);
      expect(plan.args, ['dist/server.js']);
      expect(plan.executable, isNot('/bin/zsh'));
    });

    test('source checkout launches via login-shell tsx', () {
      final parent = Directory.systemTemp.createTempSync('wafa_sup_test_');
      addTearDown(() => parent.deleteSync(recursive: true));
      final backend = _makeBackendDir(parent);

      final plan = ProcessEngineSupervisor.resolveLaunchPlan(backend.path);

      expect(plan.isBundled, isFalse);
      expect(plan.executable, '/bin/zsh');
      expect(plan.args.join(' '), contains('npx tsx src/server.ts'));
    });
  });

  group('ProcessEngineSupervisor.ensureRunning', () {
    test('adopts an already-healthy engine without spawning', () async {
      final parent = Directory.systemTemp.createTempSync('wafa_sup_test_');
      addTearDown(() => parent.deleteSync(recursive: true));
      final supervisor = ProcessEngineSupervisor(
        () async => true,
        environment: {'HOME': parent.path},
        homeDir: parent.path,
      );

      final state = await supervisor.ensureRunning();

      expect(state, isA<EngineSupervisorRunning>());
      final running = state as EngineSupervisorRunning;
      expect(running.adoptedExisting, isTrue);
      expect(running.pid, isNull);
      expect(supervisor.isSpawnedProcessRunning, isFalse);
    });

    test('fails honestly when backend cannot be found', () async {
      final parent = Directory.systemTemp.createTempSync('wafa_sup_test_');
      addTearDown(() => parent.deleteSync(recursive: true));
      final supervisor = ProcessEngineSupervisor(
        () async => false,
        environment: {'HOME': parent.path},
        homeDir: parent.path,
        healthWaitTimeout: const Duration(milliseconds: 10),
      );

      final state = await supervisor.ensureRunning();

      expect(state, isA<EngineSupervisorFailed>());
      expect(
        (state as EngineSupervisorFailed).message,
        contains(ProcessEngineSupervisor.backendDirEnvKey),
      );
    });
  });

  group('EngineSupervisorController', () {
    test('startEngine transitions to supervisor result; stopEngine stops', () async {
      final fake = FakeEngineSupervisor(
        nextState: const EngineSupervisorRunning(
          backendDir: '/fake/backend',
          pid: 4242,
        ),
      );
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(null),
          agentRepositoryProvider.overrideWithValue(const MockAgentRepository()),
          engineSupervisorProvider.overrideWithValue(fake),
        ],
      );
      addTearDown(() {
        try {
          container.dispose();
        } catch (_) {}
      });

      expect(
        container.read(engineSupervisorControllerProvider),
        isA<EngineSupervisorStopped>(),
      );

      await container
          .read(engineSupervisorControllerProvider.notifier)
          .startEngine();

      final running = container.read(engineSupervisorControllerProvider);
      expect(running, isA<EngineSupervisorRunning>());
      expect((running as EngineSupervisorRunning).pid, 4242);
      expect(fake.ensureCalls, 1);

      await container
          .read(engineSupervisorControllerProvider.notifier)
          .stopEngine();

      expect(
        container.read(engineSupervisorControllerProvider),
        isA<EngineSupervisorStopped>(),
      );
      expect(fake.stopCalled, isTrue);
    });

    test('autoStartIfEnabled launches engine when preference defaults on', () async {
      final fake = FakeEngineSupervisor(
        nextState: const EngineSupervisorRunning(backendDir: '/fake'),
      );
      final container = ProviderContainer(
        overrides: [
          agentRepositoryProvider.overrideWithValue(const MockAgentRepository()),
          engineSupervisorProvider.overrideWithValue(fake),
        ],
      );
      addTearDown(() {
        try {
          container.dispose();
        } catch (_) {}
      });

      // sharedPreferencesProvider defaults to null in tests → enabled=true
      // is the documented fallback; verify the on-path launches once.
      final launched = container
          .read(engineSupervisorControllerProvider.notifier)
          .autoStartIfEnabled();

      expect(launched, isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(fake.ensureCalls, 1);
    });
  });
}
