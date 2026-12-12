import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafa_architect_ai/core/error/either.dart';
import 'package:wafa_architect_ai/core/error/failures.dart';
import 'package:wafa_architect_ai/core/theme/wafa_theme.dart';
import 'package:wafa_architect_ai/features/chat/domain/chat_models.dart';
import 'package:wafa_architect_ai/features/engine/application/engine_controller.dart';
import 'fakes/mock_agent_repository.dart';
import 'package:wafa_architect_ai/features/orchestrator/application/orchestrator_controller.dart';
import 'fakes/mock_orchestrator_repository.dart';
import 'package:wafa_architect_ai/features/orchestrator/data/remote_orchestrator_repository.dart';
import 'package:wafa_architect_ai/features/orchestrator/domain/orchestrator_models.dart';
import 'package:wafa_architect_ai/features/orchestrator/presentation/execution_plan_card.dart';
import 'package:wafa_architect_ai/features/orchestrator/presentation/orchestration_timeline.dart';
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
        files: const ['pubspec.yaml'],
      ));

  @override
  Future<Either<Failure, ProjectTree>> loadProjectTree(String rootPath) async =>
      Right(ProjectTree(
        activeProjectPath: rootPath,
        files: const ['pubspec.yaml'],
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

const _planJson =
    '{"planId":"plan-1","status":"awaiting_approval","projectPath":"/Users/me/proj","goal":"Build X","analysis":"analysis text","architectureBlueprint":"clean arch","estimatedCostUsd":0.42,'
    '"waves":['
    '{"wave":1,"parallel":false,"tasks":[{"id":"t1","role":"architect","title":"Design","instructions":"define models","dependsOn":[],"handoffContract":"architecture.md"}]},'
    '{"wave":2,"parallel":true,"tasks":[{"id":"t2","role":"backend","title":"Implement API","dependsOn":["t1"],"handoffContract":"openapi.yaml"},{"id":"t3","role":"frontend","title":"Build UI","dependsOn":["t1"]}]}'
    ']}';

void main() {
  group('RemoteOrchestratorRepository', () {
    late Dio dio;
    late _FakeAdapter adapter;

    setUp(() {
      dio = Dio(BaseOptions(baseUrl: 'http://localhost:3333'));
      adapter = _FakeAdapter((options) async {
        switch ((options.method, options.path)) {
          case ('POST', '/api/orchestrator/plan'):
            return _json('{"plan":$_planJson}');
          case ('GET', '/api/orchestrator/plans'):
            return _json('{"plans":[$_planJson]}');
          case ('GET', '/api/orchestrator/plans/plan-1'):
            return _json('{"plan":$_planJson}');
          case ('POST', '/api/orchestrator/plans/plan-1/approve'):
            return _json('{"ok":true}');
          case ('GET', '/api/approvals/pending'):
            return _json(
              '{"approvals":[{"id":"apr-1","actionType":"risky_command","target":"rm -rf build","reason":"destructive"}]}',
            );
          case ('POST', '/api/approvals/apr-1/resolve'):
            return _json('{"ok":true}');
          default:
            return _json('{"error":"not found"}', 404);
        }
      });
      dio.httpClientAdapter = adapter;
    });

    test('generatePlan posts the goal and parses waves/task contracts',
        () async {
      final repo = RemoteOrchestratorRepository(dio: dio);
      final plan = (await repo.generatePlan(
        projectPath: '/Users/me/proj',
        goal: 'Build X',
      ))
          .fold((_) => null, (p) => p)!;
      expect(plan.planId, 'plan-1');
      expect(plan.status, PlanStatus.awaitingApproval);
      expect(plan.waves, hasLength(2));
      expect(plan.totalTasks, 3);
      expect(plan.waves.first.tasks.first.handoffContract, 'architecture.md');
      expect(plan.waves.last.parallel, isTrue);
      expect(plan.waves.last.tasks.first.dependsOn, ['t1']);
      final body = adapter.lastRequest!.data as Map<String, dynamic>;
      expect(body['goal'], 'Build X');
      expect(body['projectPath'], '/Users/me/proj');
    });

    test('listPlans and getPlan parse the plan payload', () async {
      final repo = RemoteOrchestratorRepository(dio: dio);
      final plans = (await repo.listPlans(projectPath: '/Users/me/proj'))
          .fold((_) => null, (p) => p)!;
      expect(plans.single.analysis, 'analysis text');
      expect(adapter.lastRequest!.queryParameters['projectPath'], '/Users/me/proj');

      final plan = (await repo.getPlan('plan-1')).fold((_) => null, (p) => p)!;
      expect(plan.estimatedCostUsd, closeTo(0.42, 1e-9));
    });

    test('approvePlan posts approved and synthesizes status without a body',
        () async {
      final repo = RemoteOrchestratorRepository(dio: dio);
      final plan =
          (await repo.approvePlan('plan-1', approved: true)).fold((_) => null, (p) => p)!;
      expect(plan.planId, 'plan-1');
      expect(plan.status, PlanStatus.running);
      expect(
        (adapter.lastRequest!.data as Map<String, dynamic>)['approved'],
        isTrue,
      );
    });

    test('RemoteApprovalRepository lists pending and resolves', () async {
      final repo = RemoteApprovalRepository(dio: dio);
      final items = (await repo.listPending()).fold((_) => null, (i) => i)!;
      expect(items.single.id, 'apr-1');
      expect(items.single.actionLabel, 'Risky command');

      expect((await repo.resolve('apr-1', approved: false)).isRight, isTrue);
      expect(
        (adapter.lastRequest!.data as Map<String, dynamic>)['approved'],
        isFalse,
      );
    });
  });

  test('plan status helper maps api values', () {
    expect(planStatusFromString('running'), PlanStatus.running);
    expect(planStatusFromString('rejected'), PlanStatus.rejected);
    expect(PlanStatus.completed.isTerminal, isTrue);
    expect(PlanStatus.awaitingApproval.isAwaitingApproval, isTrue);
  });

  test('OrchestratorController generates, selects, and approves a plan',
      () async {
    final repo = MockOrchestratorRepository();
    final container = ProviderContainer(
      overrides: [
        agentRepositoryProvider.overrideWithValue(const MockAgentRepository()),
        workspaceRepositoryProvider.overrideWithValue(
          const MockWorkspaceRepository(),
        ),
        projectRepositoryProvider.overrideWithValue(_FakeProjectRepository()),
        orchestratorRepositoryProvider.overrideWithValue(repo),
        approvalRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);

    await container
        .read(workspaceControllerProvider.notifier)
        .openProjectAtPath('/Users/me/proj');
    container.read(orchestratorControllerProvider);
    await Future<void>.delayed(Duration.zero);

    final plan = await container
        .read(orchestratorControllerProvider.notifier)
        .generatePlan('Ship checkout');
    expect(plan, isNotNull);
    expect(plan!.waves, hasLength(3));
    expect(
      container.read(orchestratorControllerProvider).plans,
      hasLength(1),
    );

    final approved = await container
        .read(orchestratorControllerProvider.notifier)
        .approvePlan(plan, approved: true);
    expect(approved, isTrue);
    expect(
      container.read(orchestratorControllerProvider).activePlan?.status,
      PlanStatus.running,
    );
  });

  test('ApprovalsController loads pending gates and resolves them', () async {
    final repo = MockOrchestratorRepository(
      seedApprovals: const [
        ApprovalItem(
          id: 'apr-1',
          actionType: 'risky_command',
          target: 'rm -rf build',
          reason: 'destructive',
        ),
      ],
    );
    final container = ProviderContainer(
      overrides: [
        agentRepositoryProvider.overrideWithValue(const MockAgentRepository()),
        approvalRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);

    container.read(approvalsControllerProvider);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(approvalsControllerProvider).pending, hasLength(1));

    final item = container.read(approvalsControllerProvider).pending.first;
    expect(
      await container
          .read(approvalsControllerProvider.notifier)
          .resolve(item, approved: true),
      isTrue,
    );
    expect(container.read(approvalsControllerProvider).pending, isEmpty);
    expect(repo.approvals, isEmpty);
  });

  testWidgets('ExecutionPlanCard renders waves and fires approve/reject',
      (tester) async {
    ExecutionPlan? approved;
    ExecutionPlan? rejected;
    const plan = ExecutionPlan(
      planId: 'plan-1',
      status: PlanStatus.awaitingApproval,
      projectPath: '/Users/me/proj',
      goal: 'Build X',
      analysis: 'analysis text',
      waves: [
        PlanWave(
          wave: 1,
          parallel: false,
          tasks: [
            PlanTask(
              id: 't1',
              role: 'architect',
              title: 'Design',
              handoffContract: 'architecture.md',
            ),
          ],
        ),
        PlanWave(
          wave: 2,
          parallel: true,
          tasks: [
            PlanTask(
              id: 't2',
              role: 'backend',
              title: 'Implement API',
              dependsOn: ['t1'],
            ),
          ],
        ),
      ],
      estimatedCostUsd: 0.42,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: buildWafaTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: ExecutionPlanCard(
              plan: plan,
              onApprove: (p) => approved = p,
              onReject: (p) => rejected = p,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Build X'), findsOneWidget);
    expect(find.text('Wave 1'), findsOneWidget);
    expect(find.text('Wave 2'), findsOneWidget);
    expect(find.textContaining('architecture.md'), findsOneWidget);

    await tester.tap(find.text('Approve & Run Plan'));
    expect(approved?.planId, 'plan-1');

    await tester.tap(find.text('Reject Plan'));
    expect(rejected?.planId, 'plan-1');
  });

  testWidgets('Approval, handoff, and guardrail widgets render',
      (tester) async {
    ApprovalItem? resolved;
    bool? resolvedApproved;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildWafaTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                ApprovalSafetyCard(
                  item: const ApprovalItem(
                    id: 'apr-1',
                    actionType: 'risky_command',
                    target: 'rm -rf build',
                    reason: 'destructive',
                  ),
                  onResolve: (item, approved) {
                    resolved = item;
                    resolvedApproved = approved;
                  },
                ),
                const HandoffConnectorChip(
                  handoff: HandoffInfo(
                    fromRole: 'architect',
                    toRole: 'backend',
                    contextSummary: 'ctx',
                  ),
                ),
                const GuardrailBanner(
                  guardrail: GuardrailInfo(
                    rule: 'duplicate_tool_loop',
                    detail: 'repeated call',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('rm -rf build'), findsOneWidget);
    expect(find.text('architect'), findsOneWidget);
    expect(find.text('backend'), findsOneWidget);
    expect(find.textContaining('repeated call'), findsOneWidget);

    await tester.tap(find.text('Approve'));
    expect(resolved?.id, 'apr-1');
    expect(resolvedApproved, isTrue);
    await tester.tap(find.text('Reject'));
    expect(resolvedApproved, isFalse);
  });
}
