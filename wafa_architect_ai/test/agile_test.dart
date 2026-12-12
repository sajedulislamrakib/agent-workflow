import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafa_architect_ai/core/error/either.dart';
import 'package:wafa_architect_ai/core/error/failures.dart';
import 'package:wafa_architect_ai/core/theme/wafa_theme.dart';
import 'package:wafa_architect_ai/features/agile/application/backlog_controller.dart';
import 'fakes/mock_agile_repository.dart';
import 'package:wafa_architect_ai/features/agile/data/remote_agile_repository.dart';
import 'package:wafa_architect_ai/features/agile/domain/agile_models.dart';
import 'package:wafa_architect_ai/features/agile/presentation/sprint_queue_dialog.dart';
import 'package:wafa_architect_ai/features/agile/presentation/sprint_queue_pill.dart';
import 'package:wafa_architect_ai/features/chat/application/chat_controller.dart';
import 'package:wafa_architect_ai/features/chat/domain/chat_models.dart';
import 'package:wafa_architect_ai/features/engine/application/engine_controller.dart';
import 'fakes/mock_agent_repository.dart';
import 'package:wafa_architect_ai/features/sessions/application/sessions_controller.dart';
import 'fakes/mock_session_repository.dart';
import 'package:wafa_architect_ai/features/workspace/application/workspace_controller.dart';
import 'fakes/mock_workspace_repository.dart';
import 'package:wafa_architect_ai/features/workspace/domain/project_repository.dart';
import 'package:wafa_architect_ai/features/workspace/domain/workspace_models.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;
  RequestOptions? lastRequest;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    lastRequest = options;
    return handler(options);
  }
}

ResponseBody _json(String body, [int status = 200]) => ResponseBody.fromString(
      body,
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

class _FakeProjectRepository implements ProjectRepository {
  @override
  Future<Either<Failure, ProjectTree>> openProject({
    required String sessionId,
    required String projectPath,
    bool createIfMissing = false,
  }) async =>
      Right(ProjectTree(
        activeProjectPath: projectPath,
        files: const ['pubspec.yaml', 'lib/main.dart'],
      ));

  @override
  Future<Either<Failure, ProjectTree>> loadProjectTree(String rootPath) async =>
      Right(ProjectTree(
        activeProjectPath: rootPath,
        files: const ['pubspec.yaml', 'lib/main.dart'],
      ));

  @override
  Future<Either<Failure, String>> readProjectFile(
    String rootPath,
    String relativePath,
  ) async =>
      const Right('');

  @override
  Future<Either<Failure, ProjectBackendInfo>> loadBackendInfo(
    String rootPath,
  ) async =>
      Right(ProjectBackendInfo(
        activeProjectPath: rootPath,
        detectedBackends: const [],
      ));
}

const BacklogItem _inProgress = BacklogItem(
  id: 'bl-1',
  projectPath: '/Users/me/proj',
  title: 'Login functionality',
  requirements: 'Build login endpoint + Flutter login UI',
  priority: BacklogPriority.high,
  status: BacklogStatus.inProgress,
  executionMode: BacklogExecutionMode.sdlc,
);

const BacklogItem _queued = BacklogItem(
  id: 'bl-2',
  projectPath: '/Users/me/proj',
  title: 'Signup & Email Verification',
  requirements: 'Build signup endpoint, Zod validation, Flutter signup UI',
  priority: BacklogPriority.medium,
  status: BacklogStatus.queued,
  executionMode: BacklogExecutionMode.parallelTeam,
);

void main() {
  group('RemoteAgileRepository', () {
    late Dio dio;
    late _FakeAdapter adapter;

    setUp(() {
      dio = Dio(BaseOptions(baseUrl: 'http://localhost:3333'));
      adapter = _FakeAdapter((options) async {
        switch ((options.method, options.path)) {
          case ('GET', '/api/agile/backlog'):
            return _json(
              '{"items":['
              '{"id":"bl-1","projectPath":"/Users/me/proj","title":"Login","requirements":"do login","priority":"high","status":"in_progress","executionMode":"sdlc"},'
              '{"id":"bl-2","projectPath":"/Users/me/proj","title":"Signup","requirements":"do signup","priority":"low","status":"queued","executionMode":"parallel-team"}'
              ']}',
            );
          case ('POST', '/api/agile/backlog'):
            return _json(
              '{"item":{"id":"bl-3","projectPath":"/Users/me/proj","title":"Payments","requirements":"pay","priority":"high","status":"queued","executionMode":"sdlc"},"queuePosition":2,"workerActive":true}',
            );
          case ('PATCH', '/api/agile/backlog/bl-2'):
            return _json('{"ok":true}');
          case ('DELETE', '/api/agile/backlog/bl-2'):
            return _json('{"ok":true}');
          case ('POST', '/api/agile/backlog/control'):
            return _json('{"ok":true}');
          default:
            return _json('{"error":"not found"}', 404);
        }
      });
      dio.httpClientAdapter = adapter;
    });

    test('listBacklog parses items and sends projectPath query', () async {
      final repo = RemoteAgileRepository(dio: dio);
      final items =
          (await repo.listBacklog(projectPath: '/Users/me/proj'))
              .fold((_) => null, (i) => i)!;
      expect(items, hasLength(2));
      expect(items.first.status, BacklogStatus.inProgress);
      expect(items.last.executionMode, BacklogExecutionMode.parallelTeam);
      expect(items.last.priority, BacklogPriority.low);
      expect(
        adapter.lastRequest!.queryParameters['projectPath'],
        '/Users/me/proj',
      );
    });

    test('enqueue posts the payload and parses queue position', () async {
      final repo = RemoteAgileRepository(dio: dio);
      final result = await repo.enqueue(
        projectPath: '/Users/me/proj',
        title: 'Payments',
        requirements: 'pay',
        priority: BacklogPriority.high,
        executionMode: BacklogExecutionMode.sdlc,
      );
      final enqueued = result.fold((_) => null, (e) => e)!;
      expect(enqueued.item.id, 'bl-3');
      expect(enqueued.queuePosition, 2);
      expect(enqueued.workerActive, isTrue);
      final body = adapter.lastRequest!.data as Map<String, dynamic>;
      expect(body['title'], 'Payments');
      expect(body['priority'], 'high');
      expect(body['executionMode'], 'sdlc');
    });

    test('updateItem PATCHes priority, removeItem DELETEs, controlQueue posts',
        () async {
      final repo = RemoteAgileRepository(dio: dio);

      expect(
        (await repo.updateItem(id: 'bl-2', priority: BacklogPriority.high))
            .isRight,
        isTrue,
      );
      expect(adapter.lastRequest!.method, 'PATCH');
      expect(
        (adapter.lastRequest!.data as Map<String, dynamic>)['priority'],
        'high',
      );

      expect((await repo.removeItem('bl-2')).isRight, isTrue);
      expect(adapter.lastRequest!.method, 'DELETE');

      await repo.controlQueue(projectPath: '/Users/me/proj', paused: true);
      expect(adapter.lastRequest!.path, '/api/agile/backlog/control');
      expect(
        (adapter.lastRequest!.data as Map<String, dynamic>)['action'],
        'pause',
      );
    });
  });

  test('backlog model helpers map api values', () {
    expect(backlogStatusFromString('in_progress'), BacklogStatus.inProgress);
    expect(backlogStatusFromString('done'), BacklogStatus.completed);
    expect(backlogPriorityFromString('HIGH'), BacklogPriority.high);
    expect(
      backlogModeFromString('parallel-team'),
      BacklogExecutionMode.parallelTeam,
    );
    expect(BacklogStatus.failed.isTerminal, isTrue);
  });

  test('BacklogController enqueues, removes, and toggles pause', () async {
    final repo = MockAgileRepository(seed: const [_inProgress, _queued]);
    final container = ProviderContainer(
      overrides: [
        agentRepositoryProvider.overrideWithValue(const MockAgentRepository()),
        workspaceRepositoryProvider.overrideWithValue(
          const MockWorkspaceRepository(),
        ),
        projectRepositoryProvider.overrideWithValue(_FakeProjectRepository()),
        agileRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);

    await container
        .read(workspaceControllerProvider.notifier)
        .openProjectAtPath('/Users/me/proj');
    container.read(backlogControllerProvider);
    await Future<void>.delayed(Duration.zero);

    var state = container.read(backlogControllerProvider);
    expect(state.activeCount, 1);
    expect(state.queuedCount, 1);

    final item = await container.read(backlogControllerProvider.notifier).enqueue(
          title: 'Payments',
          requirements: 'pay',
        );
    expect(item, isNotNull);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(backlogControllerProvider).queuedCount, 2);

    expect(
      await container
          .read(backlogControllerProvider.notifier)
          .removeItem(item!.id),
      isTrue,
    );
    await Future<void>.delayed(Duration.zero);
    expect(container.read(backlogControllerProvider).queuedCount, 1);

    expect(
      await container.read(backlogControllerProvider.notifier).setPaused(true),
      isTrue,
    );
    expect(container.read(backlogControllerProvider).isPaused, isTrue);
    expect(repo.paused, isTrue);

    state = container.read(backlogControllerProvider);
    expect(sprintQueueBadgeLabel(state), '1 Active • 1 Queued');
  });

  test('approving a Blueprint enqueues it and syncs phases from backlog',
      () async {
    final repo = MockAgileRepository();
    final container = ProviderContainer(
      overrides: [
        agentRepositoryProvider.overrideWithValue(const MockAgentRepository()),
        workspaceRepositoryProvider.overrideWithValue(
          const MockWorkspaceRepository(),
        ),
        sessionRepositoryProvider.overrideWithValue(
          const MockSessionRepository(),
        ),
        projectRepositoryProvider.overrideWithValue(_FakeProjectRepository()),
        agileRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);

    final sessions = container.read(sessionsControllerProvider.notifier);
    final sessionId = sessions.createNewSession();
    const blueprint = BlueprintData(
      id: 'bp-1',
      projectName: 'Wafa Architect AI',
      summary: 'Ship the desktop studio',
      stack: ['Flutter'],
      status: BlueprintStatus.awaitingApproval,
      phases: [
        BlueprintPhase(
          id: 'p1',
          number: 1,
          title: 'Foundation',
          fileCount: 2,
          status: PhaseStatus.pending,
          items: [BlueprintPhaseItem(id: 'i1', label: 'theme', done: false)],
        ),
        BlueprintPhase(
          id: 'p3',
          number: 3,
          title: 'Build',
          fileCount: 3,
          status: PhaseStatus.pending,
          items: [BlueprintPhaseItem(id: 'i2', label: 'widgets', done: false)],
        ),
      ],
    );
    sessions.appendMessages(sessionId, [
      const ChatMessage(
        id: 'm1',
        role: ChatRole.assistant,
        content: '',
        timestamp: 'now',
        blueprint: blueprint,
      ),
    ]);

    await container
        .read(workspaceControllerProvider.notifier)
        .openProjectAtPath('/Users/me/proj');
    container.read(chatControllerProvider);

    container.read(chatControllerProvider.notifier).approveBlueprint('bp-1');
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(repo.items, hasLength(1));
    final linkedId = repo.items.first.id;

    BlueprintData stored() {
      final s = container.read(sessionsControllerProvider).sessions;
      for (final session in s) {
        for (final m in session.messages) {
          if (m.blueprint?.id == 'bp-1') return m.blueprint!;
        }
      }
      throw StateError('blueprint missing');
    }

    expect(stored().backlogItemId, linkedId);
    expect(stored().status, BlueprintStatus.building);

    // Backend completes the item → all phases settle done.
    repo.setStatus(linkedId, BacklogStatus.completed);
    await container.read(backlogControllerProvider.notifier).refresh();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(stored().status, BlueprintStatus.done);
    expect(
      stored().phases.every((p) => p.status == PhaseStatus.done),
      isTrue,
    );
  });

  testWidgets('SprintQueueDialog lists Kanban sections and pause control',
      (tester) async {
    final repo = MockAgileRepository(
      seed: const [
        _inProgress,
        _queued,
        BacklogItem(
          id: 'bl-3',
          projectPath: '/Users/me/proj',
          title: 'Done feature',
          requirements: 'done',
          priority: BacklogPriority.low,
          status: BacklogStatus.completed,
          executionMode: BacklogExecutionMode.sdlc,
          summary: 'Shipped cleanly',
        ),
      ],
    );
    final container = ProviderContainer(
      overrides: [
        agentRepositoryProvider.overrideWithValue(const MockAgentRepository()),
        workspaceRepositoryProvider.overrideWithValue(
          const MockWorkspaceRepository(),
        ),
        agileRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: buildWafaTheme(),
          home: const Scaffold(body: SprintQueueDialog()),
        ),
      ),
    );
    await container
        .read(backlogControllerProvider.notifier)
        .load('/Users/me/proj');
    await tester.pumpAndSettle();

    expect(find.text('Sprint Queue'), findsOneWidget);
    expect(find.text('IN PROGRESS'), findsOneWidget);
    expect(find.text('QUEUED'), findsOneWidget);
    expect(find.text('COMPLETED'), findsOneWidget);
    expect(find.text('Login functionality'), findsOneWidget);
    expect(find.text('Signup & Email Verification'), findsOneWidget);
    expect(find.text('Queue Feature'), findsOneWidget);
    expect(find.text('Pause Queue'), findsOneWidget);
    container.dispose();
  });
}
