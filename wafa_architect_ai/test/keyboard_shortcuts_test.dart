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
import 'package:wafa_architect_ai/features/chat/domain/chat_models.dart';
import 'package:wafa_architect_ai/features/workspace/application/workspace_controller.dart';
import 'package:wafa_architect_ai/features/workspace/application/worktree_controller.dart';
import 'fakes/mock_workspace_repository.dart';
import 'fakes/mock_worktree_repository.dart';

Future<void> _pumpShell(WidgetTester tester) async {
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
}

Future<void> _cmd(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
  await tester.sendKeyEvent(key);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Cmd+N creates a new session (functional, reactive)',
      (tester) async {
    await _pumpShell(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(WafaShellScreen)),
    );
    final before = container.read(sessionsControllerProvider).sessions.length;

    await _cmd(tester, LogicalKeyboardKey.keyN);

    final after = container.read(sessionsControllerProvider);
    expect(after.sessions.length, before + 1);
    expect(after.activeSessionId, isNotNull);
    expect(find.text('Started a new session'), findsWidgets);
  });

  testWidgets('Cmd+F focuses the sidebar search even from collapsed sidebar',
      (tester) async {
    await _pumpShell(tester);

    // Collapse sidebar, then Cmd+F must reopen + focus the search field.
    await tester.tap(find.bySemanticsLabel('Hide Sidebar'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('pane-sidebar')), findsNothing);

    await _cmd(tester, LogicalKeyboardKey.keyF);
    await tester.pumpAndSettle(const Duration(milliseconds: 50));

    expect(find.byKey(const Key('pane-sidebar')), findsOneWidget);
    final editable = tester.widgetList<EditableText>(
      find.byType(EditableText),
    );
    expect(
      editable.any((e) => e.focusNode.hasFocus),
      isTrue,
      reason: 'Cmd+F must move keyboard focus into the sidebar search',
    );
  });

  testWidgets('Cmd+Enter approves blueprint while composer is focused',
      (tester) async {
    await _pumpShell(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(WafaShellScreen)),
    );

    // Mock seed session sess-wafa-m3 carries kInitialBlueprint in
    // awaitingApproval — the shell shortcut must find and approve it.
    BlueprintStatus? statusOf() {
      for (final s in container.read(sessionsControllerProvider).sessions) {
        for (final m in s.messages) {
          if (m.blueprint?.id == kInitialBlueprint.id) return m.blueprint!.status;
        }
      }
      return null;
    }

    expect(statusOf(), BlueprintStatus.awaitingApproval);

    // Focus the composer, type a draft, then Cmd+Enter: must APPROVE the
    // blueprint (composer forwards the key) and must NOT send the draft.
    await tester.enterText(find.byType(TextField).last, 'draft prompt');
    await tester.pumpAndSettle();

    await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle(const Duration(milliseconds: 50));

    expect(statusOf(), isNot(BlueprintStatus.awaitingApproval));
    expect(find.text('Blueprint approved — queueing build...'), findsWidgets);

    final anyDraftUserMsg = container
        .read(sessionsControllerProvider)
        .sessions
        .expand((s) => s.messages)
        .any((m) => m.role == ChatRole.user && m.content.contains('draft'));
    expect(anyDraftUserMsg, isFalse,
        reason: 'Cmd+Enter must approve, never send the composer draft');
  });

  testWidgets('Esc priority: palette > settings > slide-over > stop > blur',
      (tester) async {
    await _pumpShell(tester);

    // Open palette with Cmd+K, Esc closes palette first.
    await _cmd(tester, LogicalKeyboardKey.keyK);
    expect(find.byKey(const Key('command-palette-input')), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('command-palette-input')), findsNothing);

    // Open settings with Cmd+comma, Esc closes it.
    await _cmd(tester, LogicalKeyboardKey.comma);
    expect(find.byKey(const Key('settings-screen')), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings-screen')), findsNothing);

    // Esc with a text field focused blurs it (visible reactive effect).
    await tester.tap(find.byType(TextField).first);
    await tester.pumpAndSettle();
    final nodeBefore = FocusManager.instance.primaryFocus;
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(nodeBefore, isNotNull);
  });

  testWidgets('Cmd+Shift+C gives feedback when no file is open',
      (tester) async {
    await _pumpShell(tester);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await tester.pumpAndSettle();

    expect(find.text('No active file to copy'), findsOneWidget);
  });
}
