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
import 'package:wafa_architect_ai/features/shell/application/theme_controller.dart';
import 'package:wafa_architect_ai/features/workspace/application/workspace_controller.dart';
import 'package:wafa_architect_ai/features/workspace/application/worktree_controller.dart';
import 'fakes/mock_workspace_repository.dart';
import 'fakes/mock_worktree_repository.dart';
import 'package:wafa_architect_ai/main.dart';

void main() {
  group('ThemeController persistence', () {
    test('defaults to dark and persists mode changes', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      expect(container.read(themeControllerProvider), ThemeMode.dark);

      container.read(themeControllerProvider.notifier).setMode(ThemeMode.light);
      expect(container.read(themeControllerProvider), ThemeMode.light);
      expect(prefs.getString('wafa_architect_theme_mode_v1'), 'light');

      container
          .read(themeControllerProvider.notifier)
          .toggle(Brightness.light);
      expect(container.read(themeControllerProvider), ThemeMode.dark);
      expect(prefs.getString('wafa_architect_theme_mode_v1'), 'dark');
    });

    test('hydrates stored light/system theme from SharedPreferences',
        () async {
      SharedPreferences.setMockInitialValues({
        'wafa_architect_theme_mode_v1': 'system',
      });
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      expect(container.read(themeControllerProvider), ThemeMode.system);
    });
  });

  testWidgets(
      'App toggles between Dark and Light via Title Bar, Settings, Palette, and Cmd+Shift+L',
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
        child: const WafaArchitectApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Starts in dark mode.
    Scaffold scaffold = tester.widget(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, WafaColors.dark.bgBase);

    // Toggle to light via Title Bar icon button.
    await tester.tap(find.bySemanticsLabel('Switch to Light Theme'));
    await tester.pumpAndSettle();

    scaffold = tester.widget(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, WafaColors.light.bgBase);
    expect(
      tester.element(find.byType(Scaffold).first).wafaColors.accentSky,
      WafaColors.light.accentSky,
    );
    expect(prefs.getString('wafa_architect_theme_mode_v1'), 'light');

    // Toggle back to dark via Cmd+Shift+L.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await tester.pumpAndSettle();

    scaffold = tester.widget(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, WafaColors.dark.bgBase);

    // Open Command Palette and execute "Toggle Light / Dark Theme".
    await tester.tap(find.bySemanticsLabel('Open Command Palette'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Toggle Light / Dark Theme'));
    await tester.pumpAndSettle();

    scaffold = tester.widget(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, WafaColors.light.bgBase);

    // Open Settings & Shortcuts and switch via APPEARANCE selector.
    await tester.tap(find.bySemanticsLabel('Open Command Palette'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open Settings & Shortcuts'));
    await tester.pumpAndSettle();

    expect(find.text('Appearance'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Dark theme'));
    await tester.pumpAndSettle();

    scaffold = tester.widget(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, WafaColors.dark.bgBase);
    expect(prefs.getString('wafa_architect_theme_mode_v1'), 'dark');
  });
}
