import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wafa_architect_ai/core/theme/wafa_theme.dart';
import 'package:wafa_architect_ai/features/shell/application/layout_controller.dart';
import 'package:wafa_architect_ai/features/shell/presentation/wafa_shell_screen.dart';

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
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          theme: buildWafaTheme(),
          home: const WafaShellScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('pane-sidebar')), findsOneWidget);
    expect(find.byKey(const Key('pane-explorer')), findsOneWidget);

    // Toggle sidebar off via button
    await tester.tap(find.bySemanticsLabel('Hide Sidebar'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('pane-sidebar')), findsNothing);

    // Toggle sidebar back on via Cmd+B
    await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('pane-sidebar')), findsOneWidget);

    // Toggle explorer off via Cmd+\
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
