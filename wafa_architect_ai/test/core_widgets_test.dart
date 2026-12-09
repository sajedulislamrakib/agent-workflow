import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:wafa_architect_ai/core/theme/wafa_theme.dart';
import 'package:wafa_architect_ai/core/widgets/widgets.dart';
import 'package:wafa_architect_ai/features/engine/domain/tool_activity.dart';

Widget _wrapWithTheme(Widget child) {
  return MaterialApp(
    theme: buildWafaTheme(),
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('WafaTheme extensions provide exact design tokens', (tester) async {
    late WafaColors colors;
    late WafaMetrics metrics;
    await tester.pumpWidget(
      _wrapWithTheme(
        Builder(
          builder: (context) {
            colors = context.wafaColors;
            metrics = context.wafaMetrics;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(colors.bgBase, const Color(0xFF121418));
    expect(colors.accentSky, const Color(0xFF7CB4E6));
    expect(colors.accentAmber, const Color(0xFFE3B766));
    expect(metrics.sp16, 16);
    expect(metrics.radiusLarge, 14);
  });

  testWidgets('WafaToolBadge renders queued, running, done, and failed states',
      (tester) async {
    String? openedPath;
    String? toggledErrorId;

    await tester.pumpWidget(
      _wrapWithTheme(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const WafaToolBadge(
              activity: ToolActivity(
                id: 't-queued',
                kind: ToolKind.rag,
                label: 'Searching codebase',
                status: ToolStatus.queued,
              ),
            ),
            const WafaToolBadge(
              activity: ToolActivity(
                id: 't-running',
                kind: ToolKind.write,
                label: 'Writing file',
                status: ToolStatus.running,
              ),
            ),
            WafaToolBadge(
              activity: const ToolActivity(
                id: 't-done',
                kind: ToolKind.read,
                label: 'Reading lib/main.dart',
                status: ToolStatus.done,
                durationLabel: '0.4s',
                filePath: 'lib/main.dart',
                workspaceId: 'ws-1',
              ),
              onOpenFile: (wsId, path) => openedPath = '$wsId:$path',
            ),
            WafaToolBadge(
              activity: const ToolActivity(
                id: 't-failed',
                kind: ToolKind.web,
                label: 'Tavily lookup',
                status: ToolStatus.failed,
                durationLabel: '4.8s',
                errorDetails: 'HTTP 504',
              ),
              detailsOpen: false,
              onToggleDetails: (id) => toggledErrorId = id,
            ),
          ],
        ),
      ),
    );

    expect(find.text('Searching codebase'), findsOneWidget);
    expect(find.text('Writing file'), findsOneWidget);
    expect(find.text('Reading lib/main.dart'), findsOneWidget);
    expect(find.text('0.4s'), findsOneWidget);
    expect(find.text('Tavily lookup'), findsOneWidget);
    expect(find.text('Details'), findsOneWidget);

    await tester.tap(find.text('Reading lib/main.dart'));
    expect(openedPath, 'ws-1:lib/main.dart');

    await tester.tap(find.text('Details'));
    expect(toggledErrorId, 't-failed');
  });

  testWidgets('WafaButton, WafaChip, WafaStatusPill, and WafaSearchField interact',
      (tester) async {
    var buttonTapped = false;
    var retried = false;
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrapWithTheme(
        Column(
          children: [
            WafaButton(
              variant: WafaButtonVariant.primary,
              label: 'New Session',
              icon: LucideIcons.plus,
              onPressed: () => buttonTapped = true,
            ),
            WafaStatusPill(
              connected: false,
              label: 'Engine offline',
              onRetry: () => retried = true,
            ),
            WafaSearchField(
              controller: controller,
              placeholder: 'Search discussions',
            ),
          ],
        ),
      ),
    );

    await tester.tap(find.text('New Session'));
    expect(buttonTapped, isTrue);

    await tester.tap(find.text('Retry'));
    expect(retried, isTrue);

    await tester.enterText(find.byType(TextField), 'flutter');
    await tester.pump();
    expect(controller.text, 'flutter');
  });
}
