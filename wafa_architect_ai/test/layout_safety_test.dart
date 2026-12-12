import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wafa_architect_ai/core/theme/wafa_theme.dart';
import 'package:wafa_architect_ai/features/agile/application/backlog_controller.dart';
import 'package:wafa_architect_ai/features/engine/application/engine_controller.dart';
import 'package:wafa_architect_ai/features/engine/application/model_router_controller.dart';
import 'package:wafa_architect_ai/features/mcp/application/mcp_controller.dart';
import 'package:wafa_architect_ai/features/orchestrator/application/orchestrator_controller.dart';
import 'package:wafa_architect_ai/features/sessions/application/sessions_controller.dart';
import 'package:wafa_architect_ai/features/shell/application/layout_controller.dart';
import 'package:wafa_architect_ai/features/shell/domain/shell_models.dart';
import 'package:wafa_architect_ai/features/shell/presentation/settings_screen.dart';
import 'package:wafa_architect_ai/features/shell/presentation/title_bar_context_popover.dart';
import 'package:wafa_architect_ai/features/shell/presentation/wafa_shell_screen.dart';
import 'package:wafa_architect_ai/features/workspace/application/workspace_controller.dart';
import 'package:wafa_architect_ai/features/workspace/application/worktree_controller.dart';

import 'fakes/mock_agile_repository.dart';
import 'fakes/mock_agent_repository.dart';
import 'fakes/mock_mcp_repository.dart';
import 'fakes/mock_model_router_repository.dart';
import 'fakes/mock_orchestrator_repository.dart';
import 'fakes/mock_session_repository.dart';
import 'fakes/mock_workspace_repository.dart';
import 'fakes/mock_worktree_repository.dart';

ProviderScope _wrap(SharedPreferences prefs, Widget child) => ProviderScope(
  overrides: [
    sharedPreferencesProvider.overrideWithValue(prefs),
    agentRepositoryProvider.overrideWithValue(const MockAgentRepository()),
    workspaceRepositoryProvider.overrideWithValue(
      const MockWorkspaceRepository(),
    ),
    sessionRepositoryProvider.overrideWithValue(const MockSessionRepository()),
    modelRouterRepositoryProvider.overrideWithValue(
      MockModelRouterRepository(),
    ),
    worktreeRepositoryProvider.overrideWithValue(MockWorktreeRepository()),
    agileRepositoryProvider.overrideWithValue(MockAgileRepository()),
    mcpRepositoryProvider.overrideWithValue(MockMcpRepository()),
    budgetRepositoryProvider.overrideWithValue(MockMcpRepository()),
    orchestratorRepositoryProvider.overrideWithValue(
      MockOrchestratorRepository(),
    ),
    approvalRepositoryProvider.overrideWithValue(MockOrchestratorRepository()),
  ],
  child: child,
);

void main() {
  testWidgets('Shell at minimum 1200x800 has no layout overflow', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _wrap(
        prefs,
        MaterialApp(theme: buildWafaTheme(), home: const WafaShellScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Settings full-workspace at min width too.
    await tester.tap(find.bySemanticsLabel('Open Settings'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('AI Providers').first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SettingsScreen at 1000x700 has no overflow in any category', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 700);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      _wrap(
        prefs,
        MaterialApp(
          theme: buildWafaTheme(),
          home: Scaffold(body: SettingsScreen(onClose: () {})),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    for (final category in SettingsCategory.values) {
      await tester.tap(find.text(category.label).first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: category.label);
    }
  });

  testWidgets('Model popover open at 1200x800 has no overflow', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildWafaTheme(),
        home: Scaffold(
          body: Align(
            alignment: Alignment.topRight,
            child: TitleBarContextPopover(
              modelContext: const ModelContextConfig(),
              onUpdate: (_) {},
              routerModels: kFallbackRouterModels,
              activeModelId: 'local-ollama',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Flutter + Supabase'));
    await tester.pumpAndSettle();
    expect(find.text('Auto Smart Routing'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
