import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
import 'package:wafa_architect_ai/features/shell/application/layout_controller.dart';
import 'package:wafa_architect_ai/features/shell/presentation/wafa_shell_screen.dart';
import 'package:wafa_architect_ai/features/workspace/application/workspace_controller.dart';
import 'package:wafa_architect_ai/features/workspace/application/worktree_controller.dart';
import 'fakes/mock_workspace_repository.dart';
import 'fakes/mock_worktree_repository.dart';

void main() {
  testWidgets('Shell toggles left/right panes via buttons and Cmd+B / Cmd+\\',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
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

    expect(find.byKey(const Key('pane-sidebar')), findsOneWidget);
    expect(find.byKey(const Key('pane-explorer')), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Hide Sidebar'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('pane-sidebar')), findsNothing);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('pane-sidebar')), findsOneWidget);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.backslash);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('pane-explorer')), findsNothing);
  });

  testWidgets('TitleBar renames session inline on tap + submit', (tester) async {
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
        ],
        child: MaterialApp(
          theme: buildWafaTheme(),
          home: const WafaShellScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('title-bar-session-title')));
    await tester.pump();
    await tester.enterText(
      find.byKey(const Key('title-bar-rename-field')),
      'Custom Renamed Session',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byKey(const Key('title-bar-session-title')),
        matching: find.text('Custom Renamed Session'),
      ),
      findsOneWidget,
    );
  });
}
