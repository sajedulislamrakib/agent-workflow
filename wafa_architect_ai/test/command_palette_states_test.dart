import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafa_architect_ai/core/theme/wafa_theme.dart';
import 'package:wafa_architect_ai/features/agile/application/backlog_controller.dart';
import 'fakes/mock_agile_repository.dart';
import 'package:wafa_architect_ai/features/engine/application/engine_controller.dart';
import 'package:wafa_architect_ai/features/engine/application/model_router_controller.dart';
import 'fakes/mock_agent_repository.dart';
import 'fakes/mock_model_router_repository.dart';
import 'package:wafa_architect_ai/features/mcp/application/mcp_controller.dart';
import 'fakes/mock_mcp_repository.dart';
import 'package:wafa_architect_ai/features/orchestrator/application/orchestrator_controller.dart';
import 'fakes/mock_orchestrator_repository.dart';
import 'package:wafa_architect_ai/features/sessions/application/sessions_controller.dart';
import 'fakes/mock_session_repository.dart';
import 'package:wafa_architect_ai/core/error/either.dart';
import 'package:wafa_architect_ai/core/error/failures.dart';
import 'package:wafa_architect_ai/features/chat/domain/chat_models.dart';
import 'package:wafa_architect_ai/features/engine/domain/agent_event.dart';
import 'package:wafa_architect_ai/features/engine/domain/agent_repository.dart';
import 'package:wafa_architect_ai/features/sessions/domain/session_repository.dart';
import 'package:wafa_architect_ai/features/sessions/domain/session_models.dart';
import 'package:wafa_architect_ai/features/workspace/domain/workspace_repository.dart';
import 'package:wafa_architect_ai/features/workspace/domain/workspace_models.dart';
import 'package:wafa_architect_ai/features/shell/presentation/wafa_shell_screen.dart';
import 'package:wafa_architect_ai/features/workspace/application/workspace_controller.dart';
import 'package:wafa_architect_ai/features/workspace/application/worktree_controller.dart';
import 'fakes/mock_workspace_repository.dart';
import 'fakes/mock_worktree_repository.dart';

void main() {
  testWidgets('Cmd+K opens Command Palette, filters, and executes via keyboard',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          agentRepositoryProvider.overrideWithValue(const MockAgentRepository()),
          workspaceRepositoryProvider.overrideWithValue(
            const MockWorkspaceRepository(),
          ),
          sessionRepositoryProvider.overrideWithValue(
            const MockSessionRepository(),
          ),
          modelRouterRepositoryProvider.overrideWithValue(
            MockModelRouterRepository(),
          ),
          worktreeRepositoryProvider.overrideWithValue(MockWorktreeRepository()),
          agileRepositoryProvider.overrideWithValue(MockAgileRepository()),
          mcpRepositoryProvider.overrideWithValue(MockMcpRepository()),
          budgetRepositoryProvider.overrideWithValue(MockMcpRepository()),
          orchestratorRepositoryProvider
              .overrideWithValue(MockOrchestratorRepository()),
          approvalRepositoryProvider
              .overrideWithValue(MockOrchestratorRepository()),
        ],
        child: MaterialApp(
          theme: buildWafaTheme(),
          home: const WafaShellScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('command-palette-input')), findsOneWidget);
    expect(find.text('ACTIONS'), findsOneWidget);
    expect(find.text('SESSIONS'), findsOneWidget);
    expect(find.text('WORKSPACES'), findsOneWidget);
    expect(find.text('FILES'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('command-palette-input')),
      'Open Settings',
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('settings-screen')), findsOneWidget);
    expect(find.text('General'), findsWidgets);
  });

  testWidgets('Empty backend states render genuine empty UI (no preview presets)',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          agentRepositoryProvider.overrideWithValue(const _OfflineAgentRepo()),
          workspaceRepositoryProvider.overrideWithValue(
            const _EmptyWorkspaceRepo(),
          ),
          sessionRepositoryProvider.overrideWithValue(
            const _EmptySessionRepo(),
          ),
          modelRouterRepositoryProvider.overrideWithValue(
            MockModelRouterRepository(),
          ),
          worktreeRepositoryProvider.overrideWithValue(MockWorktreeRepository()),
        ],
        child: MaterialApp(
          theme: buildWafaTheme(),
          home: const WafaShellScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Backend unreachable / empty -> genuine empty states, never fake data.
    expect(find.text('Engine offline'), findsWidgets);
    expect(find.text('No discussions yet'), findsOneWidget);
    expect(find.text('No workspaces yet'), findsOneWidget);
  });
}

class _OfflineAgentRepo implements AgentRepository {
  const _OfflineAgentRepo();

  @override
  Future<Either<Failure, EngineStatusInfo>> checkHealth() async =>
      const Left(NetworkFailure(message: 'Connection refused'));

  @override
  Stream<AgentEvent> sendPrompt({
    required String sessionId,
    required String message,
    required String activeProjectPath,
    String? modelId,
    bool fastMode = false,
    List<String> mentions = const [],
    List<ChatAttachment> attachments = const [],
    AgentCancellationToken? cancelToken,
  }) =>
      const Stream.empty();

  @override
  Future<Either<Failure, Unit>> resetSession({
    required String sessionId,
    AgentCancellationToken? cancelToken,
  }) async =>
      const Right(unit);

  @override
  Future<Either<Failure, Unit>> approveBlueprint({
    required String sessionId,
    required String blueprintId,
    AgentCancellationToken? cancelToken,
  }) async =>
      const Right(unit);

  @override
  Future<Either<Failure, Unit>> requestBlueprintRevision({
    required String sessionId,
    required String blueprintId,
    required String feedback,
    AgentCancellationToken? cancelToken,
  }) async =>
      const Right(unit);
}

class _EmptyWorkspaceRepo implements WorkspaceRepository {
  const _EmptyWorkspaceRepo();

  @override
  Future<List<WorkspaceProject>> loadWorkspaces() async => const [];

  @override
  Future<String?> readFileContent(
    WorkspaceProject workspace,
    String filePath,
  ) async =>
      null;

  @override
  Stream<void> watchChanges() => const Stream.empty();
}

class _EmptySessionRepo implements SessionRepository {
  const _EmptySessionRepo();

  @override
  List<SessionItem> loadInitialSessions() => const [];

  @override
  Future<void> saveSessions(List<SessionItem> sessions) async {}

  @override
  Future<Either<Failure, List<SessionItem>>> fetchSessions() async =>
      const Right([]);

  @override
  Future<Either<Failure, SessionItem>> fetchSession(String sessionId) async =>
      const Left(ServerFailure(message: 'Not found', statusCode: 404));

  @override
  Future<Either<Failure, Unit>> deleteSession(String sessionId) async =>
      const Right(unit);
}
