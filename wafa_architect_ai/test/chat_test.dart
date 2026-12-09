import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafa_architect_ai/core/theme/wafa_theme.dart';
import 'package:wafa_architect_ai/features/chat/domain/chat_models.dart';
import 'package:wafa_architect_ai/features/chat/presentation/activity_timeline.dart';
import 'package:wafa_architect_ai/features/chat/presentation/blueprint_card.dart';
import 'package:wafa_architect_ai/features/chat/presentation/smart_composer.dart';
import 'package:wafa_architect_ai/features/engine/domain/tool_activity.dart';
import 'package:wafa_architect_ai/features/sessions/data/mock_session_repository.dart';

void main() {
  testWidgets('BlueprintCard toggles phases, approves, and submits revision',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    String? approvedId;
    String? revisionFeedback;
    BlueprintData? copiedBp;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildWafaTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: BlueprintCard(
              blueprint: kInitialBlueprint,
              onApprove: (id) => approvedId = id,
              onRequestRevision: (_, fb) => revisionFeedback = fb,
              onCopyPlan: (bp) => copiedBp = bp,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Phase 4 starts collapsed; tapping expands its items.
    expect(
      find.textContaining('Compose SessionsSidebar'),
      findsNothing,
    );
    await tester.tap(find.textContaining('Phase 4'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Compose SessionsSidebar'),
      findsOneWidget,
    );

    await tester.tap(find.text('Request Revision'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('blueprint-revision-field')),
      'Add retry backoff',
    );
    await tester.tap(find.text('Submit Revision'));
    await tester.pumpAndSettle();
    expect(revisionFeedback, 'Add retry backoff');

    await tester.tap(find.text('Copy Plan'));
    expect(copiedBp?.id, kInitialBlueprint.id);

    await tester.ensureVisible(find.text('Approve & Build'));
    await tester.tap(find.text('Approve & Build'));
    expect(approvedId, kInitialBlueprint.id);
  });

  testWidgets('SmartComposer Enter sends and Shift+Enter inserts newline',
      (tester) async {
    String? sentPrompt;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildWafaTheme(),
        home: Scaffold(
          body: Center(
            child: SmartComposer(
              isStreaming: false,
              engineConnected: true,
              endpoint: 'localhost:3333',
              activeWorkspaceName: 'wafa_architect_ai',
              attachableFilePaths: const ['lib/main.dart'],
              onSendPrompt: (p, _) => sentPrompt = p,
              onStopGeneration: () {},
              onRetryEngine: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final fieldFinder = find.byKey(const Key('smart-composer-field'));
    await tester.tap(fieldFinder);
    await tester.enterText(fieldFinder, 'Line 1');
    await tester.pump();

    // Shift+Enter should NOT send.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump();
    expect(sentPrompt, isNull);

    // Plain Enter SHOULD send.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(sentPrompt, 'Line 1');
  });

  testWidgets('ActivityTimeline collapses summary and expands error retry',
      (tester) async {
    String? retriedId;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildWafaTheme(),
        home: Scaffold(
          body: ActivityTimeline(
            activities: const [
              ToolActivity(
                id: 't1',
                kind: ToolKind.web,
                label: 'Tavily lookup',
                status: ToolStatus.failed,
                durationLabel: '4.8s',
                errorDetails: 'HTTP 504 Gateway Timeout',
              ),
            ],
            onOpenFile: (_, _) {},
            onRetryTool: (id) => retriedId = id,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('HTTP 504 Gateway Timeout'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    expect(retriedId, 't1');
  });
}
