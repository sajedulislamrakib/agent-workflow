import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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
import 'package:wafa_architect_ai/features/workspace/application/workspace_controller.dart';
import 'package:wafa_architect_ai/features/workspace/application/worktree_controller.dart';
import 'fakes/mock_workspace_repository.dart';
import 'fakes/mock_worktree_repository.dart';
import 'package:wafa_architect_ai/main.dart';

void main() {
  testWidgets('WafaArchitectApp renders three-pane shell at desktop size',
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
        child: const WafaArchitectApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('pane-sidebar')), findsOneWidget);
    expect(find.byKey(const Key('pane-canvas')), findsOneWidget);
    expect(find.byKey(const Key('pane-explorer')), findsOneWidget);
    expect(find.text('New Session'), findsOneWidget);
  });
}
