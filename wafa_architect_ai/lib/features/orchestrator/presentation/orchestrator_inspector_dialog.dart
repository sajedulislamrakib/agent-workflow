import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../application/orchestrator_controller.dart';
import 'execution_plan_card.dart';

/// Opens the Visual Wave & Handoff Inspector.
Future<void> showOrchestratorInspectorDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (_) => const OrchestratorInspectorDialog(),
  );
}

/// Visual Wave & Handoff Inspector: plan selector, wave/DAG breakdown, and the
/// Approve & Run / Reject gate for the selected plan.
class OrchestratorInspectorDialog extends ConsumerStatefulWidget {
  const OrchestratorInspectorDialog({super.key});

  @override
  ConsumerState<OrchestratorInspectorDialog> createState() =>
      _OrchestratorInspectorDialogState();
}

class _OrchestratorInspectorDialogState
    extends ConsumerState<OrchestratorInspectorDialog> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(orchestratorControllerProvider.notifier).load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final state = ref.watch(orchestratorControllerProvider);
    final notifier = ref.read(orchestratorControllerProvider.notifier);
    final active = state.activePlan;

    return WafaModalShell(
      icon: LucideIcons.network,
      title: 'Wave & Handoff Inspector',
      subtitle: state.plans.isEmpty
          ? 'No plans'
          : '${state.plans.length} plans${state.isOffline ? ' · offline' : ''}',
      width: 660,
      actions: [
        WafaButton(
          variant: WafaButtonVariant.icon,
          compact: true,
          icon: LucideIcons.refreshCw,
          tooltip: 'Refresh plans',
          semanticLabel: 'Refresh plans',
          onPressed: state.isBusy ? null : notifier.load,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.isLoading && !state.hasLoaded)
            Row(
              children: [
                Icon(
                  LucideIcons.loader2,
                  size: metrics.iconSm,
                  color: colors.accentSky,
                ),
                SizedBox(width: metrics.sp8),
                Text('Loading plans…', style: typo.small),
              ],
            )
          else if (state.plans.isEmpty)
            WafaEmptyState(
              compact: true,
              icon: LucideIcons.network,
              title: 'No execution plans',
              description:
                  'Use Auto-Plan Project to decompose a goal into '
                  'dependency-ordered waves.',
            )
          else ...[
            Wrap(
              spacing: metrics.sp4 + metrics.sp4 / 2,
              runSpacing: metrics.sp4,
              children: [
                for (final plan in state.plans)
                  WafaChip(
                    label: _chipLabel(plan.goal, plan.planId),
                    tone: plan.planId == active?.planId
                        ? WafaChipTone.sky
                        : WafaChipTone.neutral,
                    onTap: () => notifier.selectPlan(plan.planId),
                  ),
              ],
            ),
            SizedBox(height: metrics.sp12),
            if (active != null)
              ExecutionPlanCard(
                plan: active,
                busy: state.isBusy,
                onApprove: (plan) => notifier.approvePlan(plan, approved: true),
                onReject: (plan) => notifier.approvePlan(plan, approved: false),
              ),
          ],
        ],
      ),
    );
  }

  String _chipLabel(String goal, String planId) {
    if (goal.isEmpty) return planId;
    return goal.length > 26 ? '${goal.substring(0, 26)}…' : goal;
  }
}
