import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafa_architect_ai/core/theme/wafa_theme.dart';
import 'package:wafa_architect_ai/features/engine/application/engine_controller.dart';
import 'package:wafa_architect_ai/features/engine/data/mock_agent_repository.dart';
import 'package:wafa_architect_ai/features/sessions/application/sessions_controller.dart';
import 'package:wafa_architect_ai/features/sessions/data/mock_session_repository.dart';
import 'package:wafa_architect_ai/features/shell/application/state_preset_controller.dart';
import 'package:wafa_architect_ai/features/shell/presentation/wafa_shell_screen.dart';
import 'package:wafa_architect_ai/features/workspace/application/workspace_controller.dart';
import 'package:wafa_architect_ai/features/workspace/data/mock_workspace_repository.dart';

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

    expect(find.text('Settings & Keyboard Reference'), findsOneWidget);
  });

  testWidgets('State Switcher toggles all preview states cleanly',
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
        ],
        child: MaterialApp(
          theme: buildWafaTheme(),
          home: const WafaShellScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> selectPreset(AppStatePreset preset) async {
      await tester.tap(find.text('States'));
      await tester.pumpAndSettle();
      final item = find.text(preset.label);
      await tester.ensureVisible(item);
      await tester.tap(item);
      await tester.pumpAndSettle();
    }

    await selectPreset(AppStatePreset.engineOffline);
    expect(find.text('Engine offline'), findsOneWidget);

    await selectPreset(AppStatePreset.emptySessions);
    expect(find.text('No discussions yet'), findsOneWidget);
    expect(
      find.text('Good evening. What are we architecting today?'),
      findsOneWidget,
    );

    await selectPreset(AppStatePreset.noWorkspaces);
    expect(find.text('No workspaces yet'), findsOneWidget);
    expect(find.text('Select a file to inspect it'), findsOneWidget);

    await selectPreset(AppStatePreset.toolError);
    expect(find.textContaining('HTTP 504 Gateway Timeout'), findsOneWidget);
  });
}
