import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafa_architect_ai/core/theme/wafa_theme.dart';
import 'package:wafa_architect_ai/features/freelance/application/freelance_controller.dart';
import 'package:wafa_architect_ai/features/freelance/domain/upwork_job_models.dart';
import 'package:wafa_architect_ai/features/freelance/presentation/freelance_screen.dart';

/// Ranked-jobs UI: economics on cards, below-floor section collapsed by
/// default (spec success criteria 2–3), honest disconnected state.
void main() {
  final now = DateTime.now();

  UpworkJob job({
    required String id,
    required double max,
    bool verified = false,
    int? connects,
  }) => UpworkJob(
    id: id,
    title: 'Job $id',
    description: 'A real brief for $id',
    budget: '\$${max.toInt()}',
    postedAt: now.subtract(const Duration(hours: 2)),
    budgetMaxUsd: max,
    clientPaymentVerified: verified,
    connectsCost: connects,
  );

  Widget wrap(FreelanceController controller) => ProviderScope(
    overrides: [
      freelanceControllerProvider.overrideWith(() => controller),
    ],
    child: MaterialApp(
      theme: buildWafaTheme(),
      home: const FreelanceScreen(),
    ),
  );

  testWidgets('shows ranked jobs with economics and verified badge', (
    tester,
  ) async {
    final controller = _FixedFreelance(
      FreelanceConnected(
        jobs: [
          job(id: 'big', max: 9000, verified: true, connects: 16),
          job(id: 'small', max: 400),
        ],
        aboveFloorCount: 1,
      ),
    );

    await tester.pumpWidget(wrap(controller));
    await tester.pumpAndSettle();

    expect(find.text('Job big'), findsOneWidget);
    expect(find.text('\$9000'), findsOneWidget);
    expect(find.text('Payment verified'), findsOneWidget);
    expect(find.text('16 Connects to apply'), findsOneWidget);
    expect(find.text('Posted 2h ago'), findsOneWidget);
  });

  testWidgets('below-floor jobs are collapsed until expanded', (tester) async {
    final controller = _FixedFreelance(
      FreelanceConnected(
        jobs: [
          job(id: 'high', max: 5000),
          job(id: 'low', max: 300),
        ],
        aboveFloorCount: 1,
      ),
    );

    await tester.pumpWidget(wrap(controller));
    await tester.pumpAndSettle();

    expect(find.text('Job high'), findsOneWidget);
    expect(find.textContaining('Below your'), findsOneWidget);
    expect(find.text('Job low'), findsNothing);

    await tester.tap(find.textContaining('Below your'));
    await tester.pumpAndSettle();
    expect(find.text('Job low'), findsOneWidget);
  });

  testWidgets('ready state offers discovery paths, never a dead end', (
    tester,
  ) async {
    // Both the legacy disconnected state and the new ready state render
    // the three-path ready body (V2 delta spec).
    for (final state in <FreelanceState>[
      const FreelanceDisconnected(),
      const FreelanceReady(),
    ]) {
      final controller = _FixedFreelance(state);

      await tester.pumpWidget(wrap(controller));
      await tester.pumpAndSettle();

      expect(find.text('Find your next job'), findsOneWidget);
      expect(find.text('Search my job alerts'), findsOneWidget);
      expect(find.text('Browse Upwork & capture jobs'), findsOneWidget);
      expect(find.text('Connect Upwork API'), findsOneWidget);
    }
  });
}

class _FixedFreelance extends FreelanceController {
  _FixedFreelance(this._state);
  final FreelanceState _state;

  @override
  FreelanceState build() => _state;
}
