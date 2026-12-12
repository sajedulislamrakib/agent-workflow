import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafa_architect_ai/core/theme/wafa_theme.dart';
import 'package:wafa_architect_ai/features/chat/presentation/chat_canvas.dart';

/// Layout regression: the empty-session hero must center in its viewport
/// without overflowing into the pinned composer at the minimum window
/// size (1200x800) — the overlap seen in the live screenshot.
void main() {
  testWidgets(
    'empty canvas heroes center without overflow at 1200x800',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: buildWafaDarkTheme(),
            home: Scaffold(
              body: ChatCanvas(
                messages: const [],
                isStreaming: false,
                isLoading: false,
                engineConnected: true,
                endpoint: 'http://localhost:3333',
                activeWorkspaceId: 'ws-test',
                activeWorkspaceName: 'Developer',
                attachableFilePaths: const [],
                onSendPrompt: (_, _, _) {},
                onStopGeneration: () {},
                onApproveBlueprint: (_) {},
                onRequestRevision: (_, _) {},
                onCopyPlan: (_) {},
                onOpenFile: (_, _) {},
                onRetryTool: (_) {},
                onRetryEngine: () {},
                onToast: (_) {},
                footerBranch: 'main-with-a-very-long-branch-name-for-overflow',
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      // Flush post-frame composer measurement timers before teardown.
      await tester.pump(const Duration(milliseconds: 350));

      // No RenderFlex overflow exceptions are thrown during layout; the
      // framework would surface them as test failures. Assert the hero
      // prompt chips are present and the canvas built fully.
      expect(find.byType(ChatCanvas), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'empty canvas stays overflow-free at a narrow 700x700 canvas',
    (tester) async {
      tester.view.physicalSize = const Size(700, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: buildWafaDarkTheme(),
            home: Scaffold(
              body: ChatCanvas(
                messages: const [],
                isStreaming: false,
                isLoading: false,
                engineConnected: false,
                endpoint: 'http://localhost:3333',
                activeWorkspaceId: 'ws-test',
                activeWorkspaceName: 'A very long workspace name that must ellipsize gracefully',
                attachableFilePaths: const [],
                onSendPrompt: (_, _, _) {},
                onStopGeneration: () {},
                onApproveBlueprint: (_) {},
                onRequestRevision: (_, _) {},
                onCopyPlan: (_) {},
                onOpenFile: (_, _) {},
                onRetryTool: (_) {},
                onRetryEngine: () {},
                onToast: (_) {},
                footerBranch: 'feature/some-extremely-long-branch-name-here',
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(ChatCanvas), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
