import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafa_architect_ai/core/theme/wafa_theme.dart';
import 'package:wafa_architect_ai/features/chat/domain/chat_models.dart';
import 'package:wafa_architect_ai/features/chat/presentation/activity_timeline.dart';
import 'package:wafa_architect_ai/features/chat/presentation/blueprint_card.dart';
import 'package:wafa_architect_ai/features/chat/presentation/message_widgets.dart';
import 'package:wafa_architect_ai/features/chat/presentation/smart_composer.dart';
import 'package:wafa_architect_ai/features/engine/domain/tool_activity.dart';

import 'fakes/mock_session_repository.dart';

void main() {
  testWidgets('BlueprintCard toggles phases, approves, and submits revision', (
    tester,
  ) async {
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
    expect(find.textContaining('Compose SessionsSidebar'), findsNothing);
    await tester.tap(find.textContaining('Phase 4'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Compose SessionsSidebar'), findsOneWidget);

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

  testWidgets('SmartComposer Enter sends and Shift+Enter inserts newline', (
    tester,
  ) async {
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
              onSendPrompt: (p, _, _) => sentPrompt = p,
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

  testWidgets(
    'SmartComposer Fast Mode toggle renders and /fast prefix sends fast',
    (tester) async {
      String? sentPrompt;
      bool? sentFast;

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
                attachableFilePaths: const [],
                fastMode: false,
                onToggleFastMode: () {},
                onSendPrompt: (p, _, fast) {
                  sentPrompt = p;
                  sentFast = fast;
                },
                onStopGeneration: () {},
                onRetryEngine: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Fast Mode'), findsOneWidget);

      final fieldFinder = find.byKey(const Key('smart-composer-field'));
      await tester.tap(fieldFinder);
      await tester.enterText(fieldFinder, '/fast Explain Riverpod briefly');
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      expect(sentPrompt, 'Explain Riverpod briefly');
      expect(sentFast, isTrue);
    },
  );

  testWidgets('ActivityTimeline collapses summary and expands error retry', (
    tester,
  ) async {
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

  testWidgets('ActivityTimeline live status: running tool + routing', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildWafaTheme(),
        home: Scaffold(
          body: ActivityTimeline(
            activities: const [
              ToolActivity(
                id: 'read_project_file',
                kind: ToolKind.read,
                label: 'Reading lib/main.dart',
                status: ToolStatus.running,
              ),
            ],
            liveStatus: 'Debugger · qwen2.5-coder:7b (High)',
            onOpenFile: (_, _) {},
          ),
        ),
      ),
    );
    await tester.pump();

    // Live line = routing + running tool (no elapsed suffix at 0s).
    expect(
      find.text('Debugger · qwen2.5-coder:7b (High) — Reading lib/main.dart'),
      findsOneWidget,
    );
    // Running badges are expanded by default.
    expect(find.text('Reading lib/main.dart'), findsWidgets);
    expect(find.text('Collapse'), findsOneWidget);
  });

  testWidgets('ActivityTimeline idle summary uses tool durations', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildWafaTheme(),
        home: Scaffold(
          body: ActivityTimeline(
            activities: const [
              ToolActivity(
                id: 't1',
                kind: ToolKind.read,
                label: 'Reading a.dart',
                status: ToolStatus.done,
                durationLabel: '2.0s',
              ),
              ToolActivity(
                id: 't2',
                kind: ToolKind.write,
                label: 'Writing b.dart',
                status: ToolStatus.done,
                durationLabel: '1.5s',
              ),
            ],
            onOpenFile: (_, _) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Used 2 tools in 3.5s'), findsOneWidget);
  });

  testWidgets('AssistantMessageColumn shows live strip without tools', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildWafaTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: AssistantMessageColumn(
              message: ChatMessage(
                id: 'm1',
                role: ChatRole.assistant,
                content: '',
                timestamp: '12:00',
                isStreaming: true,
                activitySummary: 'Debugger · qwen2.5-coder:7b (High)',
              ),
              activeWorkspaceId: 'ws-1',
              onOpenFile: (_, _) {},
              onRetryTool: (_) {},
              onApproveBlueprint: (_) {},
              onRequestRevision: (_, _) {},
              onCopyPlan: (_) {},
              onToast: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Debugger · qwen2.5-coder:7b (High)'), findsOneWidget);
  });

  testWidgets('AssistantMessageColumn hides live strip when idle', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildWafaTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: AssistantMessageColumn(
              message: ChatMessage(
                id: 'm1',
                role: ChatRole.assistant,
                content: 'The answer is 42.',
                timestamp: '12:00',
                activitySummary: 'Used 1 tools',
              ),
              activeWorkspaceId: 'ws-1',
              onOpenFile: (_, _) {},
              onRetryTool: (_) {},
              onApproveBlueprint: (_) {},
              onRequestRevision: (_, _) {},
              onCopyPlan: (_) {},
              onToast: (_) {},
            ),
          ),
        ),
      ),
    );
    // No pumpAndSettle: the streaming caret/pulse animations repeat
    // forever and would never settle.
    await tester.pump();

    // Idle + no tools: strip must not linger with the final summary
    // (the timeline owns that copy; here there are no activities, so
    // nothing renders — the prose carries the turn).
    expect(find.text('Used 1 tools'), findsNothing);
    expect(find.text('The answer is 42.'), findsOneWidget);
  });
}
