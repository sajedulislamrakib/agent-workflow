import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafa_architect_ai/core/theme/wafa_theme.dart';
import 'package:wafa_architect_ai/features/chat/domain/composer_models.dart';
import 'package:wafa_architect_ai/features/chat/presentation/smart_composer.dart';
import 'package:wafa_architect_ai/features/engine/domain/agent_role.dart';

void main() {
  group('Kilo composer', () {
    late List<({String prompt, List<String> mentions, bool fast})> sent;
    late String? selectedModel;
    late ReasoningEffort? selectedEffort;

    Future<void> pumpComposer(
      WidgetTester tester, {
      bool streaming = false,
      List<RouterModel> models = const [],
      String? activeModelId,
      ReasoningEffort? effort,
      int pendingApprovals = 0,
    }) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      sent = [];
      await tester.pumpWidget(
        MaterialApp(
          theme: buildWafaTheme(),
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: SmartComposer(
                  key: const Key('composer-under-test'),
                  isStreaming: streaming,
                  engineConnected: true,
                  endpoint: 'http://localhost:3333',
                  activeWorkspaceName: 'agent-workflow',
                  attachableFilePaths: const ['lib/main.dart'],
                  onSendPrompt: (prompt, mentions, fastMode) {
                    sent.add((
                      prompt: prompt,
                      mentions: mentions,
                      fast: fastMode,
                    ));
                  },
                  onStopGeneration: () {},
                  onRetryEngine: () {},
                  commands: kBundledSlashCommands,
                  routerModels: models,
                  activeModelId: activeModelId,
                  supervisorEffort: effort,
                  onSelectModel: (id) => selectedModel = id,
                  onSelectEffort: (e) => selectedEffort = e,
                  pendingApprovalCount: pendingApprovals,
                  footerBranch: 'main',
                  sessionInputTokens: 712100,
                  sessionOutputTokens: 27900,
                  sessionCostUsd: 0,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('footer strip shows workspace, branch, and token totals', (
      tester,
    ) async {
      await pumpComposer(tester);
      expect(find.text('agent-workflow'), findsOneWidget);
      expect(find.text('main'), findsOneWidget);
      expect(find.textContaining('712.1K'), findsOneWidget);
      expect(find.textContaining('27.9K'), findsOneWidget);
      expect(find.textContaining('\$0.00'), findsOneWidget);
    });

    testWidgets('mode menu reflects slash prefix and rewrites on select', (
      tester,
    ) async {
      await pumpComposer(tester);
      final field = find.byKey(const Key('smart-composer-field'));

      // Typing /debug reflects Debug mode in the bar.
      await tester.enterText(field, '/debug ');
      await tester.pumpAndSettle();
      expect(find.text('Debug'), findsWidgets);

      // Selecting Plan rewrites the prefix (single source of truth).
      await tester.tap(find.text('Debug').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Plan').last);
      await tester.pumpAndSettle();
      final planField = tester.widget<TextField>(field);
      expect(planField.controller!.text, startsWith('/plan '));
      expect(find.text('Plan'), findsWidgets);
    });

    testWidgets('slash palette filters, navigates, applies, and Esc closes', (
      tester,
    ) async {
      await pumpComposer(tester);
      final field = find.byKey(const Key('smart-composer-field'));

      await tester.enterText(field, '/');
      await tester.pumpAndSettle();
      expect(find.text('/plan'), findsOneWidget);
      expect(find.text('/debug'), findsOneWidget);

      // Filter narrows to matching commands.
      await tester.enterText(field, '/deb');
      await tester.pumpAndSettle();
      expect(find.text('/debug'), findsOneWidget);
      expect(find.text('/plan'), findsNothing);

      // Enter applies the highlighted (first) command as an inline
      // chip; the field itself stays command-free (command-only).
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).controller!.text, isEmpty);
      expect(find.text('/debug'), findsOneWidget);
      expect(find.byKey(const Key('remove-command-chip')), findsOneWidget);

      // Esc closes the palette without clearing text.
      await tester.enterText(field, '/');
      await tester.pumpAndSettle();
      expect(find.text('/plan'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('/plan'), findsNothing);
    });

    testWidgets('slash palette scrolls to selection past visible rows', (
      tester,
    ) async {
      await pumpComposer(tester);
      final field = find.byKey(const Key('smart-composer-field'));

      await tester.enterText(field, '/');
      await tester.pumpAndSettle();
      expect(
        find.text('/sdlc'),
        findsNothing,
        reason: 'only 6 rows visible initially',
      );

      // Arrow down 8 times → index 8 (/sdlc); list must auto-scroll so
      // the highlighted row (+counter) is on screen, then Enter applies.
      for (var i = 0; i < 8; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
      }
      expect(find.text('9 of 10 • ↑↓ Enter'), findsOneWidget);
      expect(
        find.text('/sdlc'),
        findsOneWidget,
        reason: 'selected row must be scrolled into view',
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).controller!.text, isEmpty);
      expect(find.text('/sdlc'), findsOneWidget);
    });

    testWidgets('@ palette filters files, navigates, attaches as chip', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final sentPrompts = <String>[];
      List<String> sentMentions = const [];
      await tester.pumpWidget(
        MaterialApp(
          theme: buildWafaTheme(),
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: SmartComposer(
                  key: const Key('composer-mention'),
                  isStreaming: false,
                  engineConnected: true,
                  endpoint: 'http://localhost:3333',
                  activeWorkspaceName: 'ws',
                  attachableFilePaths: const [
                    'lib/main.dart',
                    'lib/core/theme/wafa_theme.dart',
                    'README.md',
                    'pubspec.yaml',
                    'AGENTS.md',
                  ],
                  onSendPrompt: (p, m, _) {
                    sentPrompts.add(p);
                    sentMentions = m;
                  },
                  onStopGeneration: () {},
                  onRetryEngine: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final field = find.byKey(const Key('smart-composer-field'));

      // Typing @opens the palette with all files; filter narrows.
      await tester.enterText(field, 'see @');
      await tester.pumpAndSettle();
      expect(find.text('MENTION FILE'), findsOneWidget);
      // Root-level files render name + identical path text (2 widgets).
      expect(find.text('README.md'), findsWidgets);
      await tester.enterText(field, 'see @read');
      await tester.pumpAndSettle();
      expect(find.text('README.md'), findsWidgets);
      expect(find.text('AGENTS.md'), findsNothing);

      // Enter attaches as chip, strips the typed token, keeps typing.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('README.md'), findsWidgets);
      expect(
        tester.widget<TextField>(field).controller!.text,
        'see ',
        reason: '@query token must be stripped after attach',
      );

      // Arrow navigation selects another file; mouse hover also works.
      await tester.enterText(field, 'see @');
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('lib/core/theme/wafa_theme.dart'), findsWidgets);

      // Sending carries both mentions.
      await tester.enterText(field, 'review these');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send'));
      await tester.pumpAndSettle();
      expect(sentPrompts, ['review these']);
      expect(
        sentMentions,
        containsAll(['README.md', 'lib/core/theme/wafa_theme.dart']),
      );
    });

    testWidgets(
      'pointer wheel over open palette scrolls it, not the page behind',
      (tester) async {
        // Repro for the reported bug: palette renders above the timeline
        // in a Stack, so wheel events pass through to the page scroll.
        var wheelSeen = 0.0;
        await tester.pumpWidget(
          MaterialApp(
            theme: buildWafaTheme(),
            home: Scaffold(
              body: Column(
                children: [
                  Expanded(
                    child: NotificationListener<ScrollNotification>(
                      onNotification: (n) {
                        wheelSeen += n.metrics.pixels;
                        return false;
                      },
                      child: ListView.builder(
                        itemCount: 40,
                        itemBuilder: (_, i) =>
                            SizedBox(height: 120, child: Text('Page row $i')),
                      ),
                    ),
                  ),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: SmartComposer(
                      key: const Key('composer-wheel'),
                      isStreaming: false,
                      engineConnected: true,
                      endpoint: 'http://localhost:3333',
                      activeWorkspaceName: 'ws',
                      attachableFilePaths: const [
                        'lib/main.dart',
                        'lib/core/theme/wafa_theme.dart',
                        'lib/features/main.dart',
                        'lib/features/core.dart',
                        'lib/features/theme.dart',
                        'lib/features/chat.dart',
                        'lib/features/shell.dart',
                        'lib/features/engine.dart',
                        'lib/features/workspace.dart',
                        'lib/features/tests.dart',
                        'lib/features/extra.dart',
                        'lib/features/more.dart',
                      ],
                      onSendPrompt: (_, _, _) {},
                      onStopGeneration: () {},
                      onRetryEngine: () {},
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final field = find.byKey(const Key('smart-composer-field'));
        await tester.enterText(field, 'see @lib');
        await tester.pumpAndSettle();
        expect(find.text('MENTION FILE'), findsOneWidget);
        expect(
          find.text('lib/features/more.dart'),
          findsNothing,
          reason: '12 rows, only 8 visible initially',
        );

        final paletteRow = find.text('lib/core/theme/wafa_theme.dart');
        final origin = tester.getCenter(paletteRow);
        final before = wheelSeen;
        await tester.sendEventToBinding(
          PointerScrollEvent(
            position: origin,
            scrollDelta: const Offset(0, 5 * 40),
            kind: PointerDeviceKind.mouse,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();

        expect(
          find.text('lib/features/more.dart'),
          findsOneWidget,
          reason: 'wheel over palette must scroll the palette',
        );
        expect(
          wheelSeen,
          before,
          reason: 'wheel over palette must not scroll the page behind',
        );
      },
    );

    testWidgets('Enter with palette open selects suggestion, never sends', (
      tester,
    ) async {
      await pumpComposer(tester);
      final field = find.byKey(const Key('smart-composer-field'));

      // Slash: Enter selects /debug into the input; nothing sent.
      await tester.enterText(field, '/deb');
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(sent, isEmpty, reason: 'palette Enter must select, not send /deb');
      expect(tester.widget<TextField>(field).controller!.text, isEmpty);
      expect(find.text('/debug'), findsOneWidget);

      // Second Enter (palette now closed) sends the typed command.
      await tester.enterText(field, '/debug fix the crash');
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(sent.map((s) => s.prompt), ['/debug fix the crash']);

      // Click/tap a palette row only selects — must not send either.
      await tester.enterText(field, '/plan');
      await tester.pumpAndSettle();
      // Tap the highlighted /plan row via its unique label (the command
      // text also lives in the input, so find.text('/plan') is ambiguous).
      await tester.tap(find.text('Autonomous Plan & Orchestrate'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(field).controller!.text,
        isEmpty,
        reason:
            'tap must activate the inline command chip, keeping the '
            'field editable and command-free',
      );
      expect(find.text('/plan'), findsWidgets);
      expect(sent.map((s) => s.prompt), [
        '/debug fix the crash',
      ], reason: 'tap must never send the conversation');
    });

    testWidgets('command chip sends command-only prefix and is removable', (
      tester,
    ) async {
      await pumpComposer(tester);
      final field = find.byKey(const Key('smart-composer-field'));

      // Select /plan → inline chip appears, field stays empty.
      await tester.enterText(field, '/plan');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Autonomous Plan & Orchestrate'));
      await tester.pumpAndSettle();
      expect(find.text('/plan'), findsWidgets);
      expect(find.byKey(const Key('remove-command-chip')), findsOneWidget);
      expect(tester.widget<TextField>(field).controller!.text, isEmpty);

      // Type the prompt, send → payload is "/plan <typed>" (no label).
      await tester.enterText(field, 'outline the rollout');
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(sent.map((s) => s.prompt), ['/plan outline the rollout']);

      // Chip is gone after send; removing it keeps typed text intact.
      expect(find.byKey(const Key('remove-command-chip')), findsNothing);
      await tester.enterText(field, '/debug');
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await tester.enterText(field, 'keep this text');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('remove-command-chip')));
      await tester.pumpAndSettle();
      expect(find.text('/debug'), findsNothing);
      expect(
        tester.widget<TextField>(field).controller!.text,
        'keep this text',
      );
      // Sending after removal carries no command prefix.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(sent.map((s) => s.prompt), [
        '/plan outline the rollout',
        'keep this text',
      ]);
    });

    testWidgets('command chip aligns with the field first line', (
      tester,
    ) async {
      await pumpComposer(tester);
      final field = find.byKey(const Key('smart-composer-field'));
      await tester.enterText(field, '/plan');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Autonomous Plan & Orchestrate'));
      await tester.pumpAndSettle();

      // Regression: the chip used to sit ~7px below the text line
      // (padding-based height + top-pad hack). Chip text must now be
      // vertically centered on the field's first line: field top +
      // half of body line height (14 * 1.6 = 22.4 → 11.2).
      final fieldTop = tester.getTopLeft(find.byType(EditableText)).dy;
      final firstLineCenter = fieldTop + 11.2;
      final chipTextCenter = tester.getCenter(find.text('/plan').first).dy;
      expect(
        (chipTextCenter - firstLineCenter).abs(),
        lessThanOrEqualTo(2.0),
        reason:
            'chip text center ($chipTextCenter) must sit on the first '
            'text line (center $firstLineCenter)',
      );
      final removeCenter = tester
          .getCenter(find.byKey(const Key('remove-command-chip')))
          .dy;
      expect(
        (removeCenter - firstLineCenter).abs(),
        lessThanOrEqualTo(2.0),
        reason: 'remove icon must share the first-line center',
      );
    });

    testWidgets('@ with no files shows an honest empty state', (tester) async {
      await pumpComposer(tester);
      final field = find.byKey(const Key('smart-composer-field'));
      await tester.enterText(field, '@anything');
      await tester.pumpAndSettle();
      expect(find.text('No files match "@anything".'), findsOneWidget);
    });

    testWidgets('model picker trigger opens rail menu; effort footer selects', (
      tester,
    ) async {
      const model = RouterModel(
        id: 'or-claude',
        label: 'Claude Sonnet 4 (OpenRouter)',
        provider: 'openai-compatible',
        modelName: 'anthropic/claude-sonnet-4',
        baseURL: 'https://openrouter.ai/api/v1',
        tier: 'coding',
      );
      await pumpComposer(
        tester,
        models: const [model],
        activeModelId: 'or-claude',
        effort: ReasoningEffort.high,
      );

      expect(find.byTooltip('Select model and effort'), findsOneWidget);
      await tester.tap(find.byTooltip('Select model and effort'));
      await tester.pumpAndSettle();

      // Rail + grouped row + effort footer render.
      expect(find.text('Claude Sonnet 4 (OpenRouter)'), findsWidgets);
      expect(find.text('Effort'), findsOneWidget);
      expect(find.text('High'), findsWidgets);

      await tester.tap(find.text('Med').first);
      await tester.pumpAndSettle();
      expect(selectedEffort, ReasoningEffort.medium);

      // Menu is still open (effort tap doesn't dismiss) → select the model.
      final row = find.text('Claude Sonnet 4 (OpenRouter)').last;
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(selectedModel, 'or-claude');
    });

    testWidgets('pending approval badge renders (Manual, never auto)', (
      tester,
    ) async {
      await pumpComposer(tester, pendingApprovals: 2);
      expect(find.text('Manual'), findsOneWidget);
    });

    testWidgets('while streaming Send becomes Queue and drains on stream end', (
      tester,
    ) async {
      await pumpComposer(tester, streaming: true);
      final field = find.byKey(const Key('smart-composer-field'));
      expect(find.text('Queue'), findsOneWidget);
      expect(find.text('Stop'), findsOneWidget);

      await tester.enterText(field, 'next prompt');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Queue'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Queued: next prompt'), findsOneWidget);
      expect(sent, isEmpty);
      // Drain-on-stream-end is covered by the dedicated test below
      // (same-key rebuild retains composer state).
    });

    testWidgets('queued draft drains exactly once when streaming ends', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final sentPrompts = <String>[];

      Widget buildComposer(bool streaming) => MaterialApp(
        theme: buildWafaTheme(),
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: SmartComposer(
                key: const Key('composer-drain'),
                isStreaming: streaming,
                engineConnected: true,
                endpoint: 'http://localhost:3333',
                activeWorkspaceName: 'ws',
                attachableFilePaths: const [],
                onSendPrompt: (p, _, _) => sentPrompts.add(p),
                onStopGeneration: () {},
                onRetryEngine: () {},
              ),
            ),
          ),
        ),
      );

      await tester.pumpWidget(buildComposer(true));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('smart-composer-field')),
        'queued work',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Queue'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Queued: queued work'), findsOneWidget);

      // Stream ends (same widget key → state retained) → drains once.
      await tester.pumpWidget(buildComposer(false));
      await tester.pumpAndSettle();
      expect(sentPrompts, ['queued work']);
      expect(find.textContaining('Queued:'), findsNothing);

      // A second rebuild with streaming still false must not re-send.
      await tester.pumpWidget(buildComposer(false));
      await tester.pumpAndSettle();
      expect(sentPrompts, ['queued work']);
    });
  });
}
