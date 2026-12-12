import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/orchestrator_models.dart';

/// Interactive Execution Plan Blueprint card: wave breakdown with per-task
/// dependencies / handoff contracts, plus Approve & Run Plan / Reject Plan.
class ExecutionPlanCard extends StatelessWidget {
  const ExecutionPlanCard({
    super.key,
    required this.plan,
    required this.onApprove,
    required this.onReject,
    this.busy = false,
    this.onInspect,
  });

  final ExecutionPlan plan;
  final ValueChanged<ExecutionPlan> onApprove;
  final ValueChanged<ExecutionPlan> onReject;
  final bool busy;
  final ValueChanged<ExecutionPlan>? onInspect;

  WafaChipTone get _statusTone => switch (plan.status) {
        PlanStatus.awaitingApproval => WafaChipTone.amber,
        PlanStatus.running => WafaChipTone.sky,
        PlanStatus.completed => WafaChipTone.success,
        PlanStatus.failed => WafaChipTone.error,
        PlanStatus.rejected => WafaChipTone.neutral,
      };

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final canApprove = plan.status.isAwaitingApproval && !busy;

    return Container(
      margin: EdgeInsets.only(top: metrics.sp16),
      decoration: BoxDecoration(
        color: colors.bgElevated,
        borderRadius: BorderRadius.circular(metrics.radiusLarge),
        border: Border.all(color: colors.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.all(metrics.sp16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: metrics.compactHeight,
                  height: metrics.compactHeight,
                  decoration: BoxDecoration(
                    color: colors.tintFill(colors.accentSky),
                    borderRadius: BorderRadius.circular(metrics.radiusSmall),
                    border: Border.all(color: colors.tintBorder(colors.accentSky)),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    LucideIcons.network,
                    size: metrics.iconMd,
                    color: colors.accentSky,
                  ),
                ),
                SizedBox(width: metrics.sp12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Execution Plan',
                        style: typo.micro.copyWith(color: colors.textMuted),
                      ),
                      SizedBox(height: metrics.sp4 / 2),
                      Text(
                        plan.goal,
                        style: typo.body.copyWith(fontWeight: FontWeight.w600),
                      ),
                      if (plan.analysis.isNotEmpty) ...[
                        SizedBox(height: metrics.sp4),
                        Text(plan.analysis, style: typo.small),
                      ],
                    ],
                  ),
                ),
                SizedBox(width: metrics.sp12),
                Wrap(
                  spacing: metrics.sp4 + metrics.sp4 / 2,
                  runSpacing: metrics.sp4,
                  children: [
                    WafaChip(
                      label: '${plan.waves.length} waves',
                      tone: WafaChipTone.neutral,
                    ),
                    WafaChip(
                      label: '${plan.totalTasks} tasks',
                      tone: WafaChipTone.neutral,
                    ),
                    WafaChip(label: plan.status.label, tone: _statusTone),
                    if (plan.estimatedCostUsd != null)
                      WafaChip(
                        label: '\$${plan.estimatedCostUsd!.toStringAsFixed(2)}',
                        tone: WafaChipTone.neutral,
                      ),
                  ],
                ),
              ],
            ),
          ),
          for (final wave in plan.waves) _WaveSection(wave: wave),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: metrics.sp16,
              vertical: metrics.sp8 + metrics.sp4 / 2,
            ),
            decoration: BoxDecoration(
              color: colors.bgSurface.withValues(alpha: 0.5),
              border: Border(top: BorderSide(color: colors.borderSubtle)),
            ),
            child: Row(
              children: [
                WafaButton(
                  variant: WafaButtonVariant.primary,
                  compact: true,
                  icon: plan.status.isAwaitingApproval
                      ? LucideIcons.play
                      : LucideIcons.loader2,
                  label: switch (plan.status) {
                    PlanStatus.awaitingApproval => 'Approve & Run Plan',
                    PlanStatus.running => 'Running Waves…',
                    PlanStatus.completed => 'Plan Complete',
                    PlanStatus.failed => 'Plan Failed',
                    PlanStatus.rejected => 'Plan Rejected',
                  },
                  onPressed: canApprove ? () => onApprove(plan) : null,
                ),
                SizedBox(width: metrics.sp8),
                WafaButton(
                  variant: WafaButtonVariant.secondary,
                  compact: true,
                  icon: LucideIcons.x,
                  label: 'Reject Plan',
                  onPressed: plan.status.isAwaitingApproval && !busy
                      ? () => onReject(plan)
                      : null,
                ),
                if (onInspect != null) ...[
                  SizedBox(width: metrics.sp8),
                  WafaButton(
                    variant: WafaButtonVariant.ghost,
                    compact: true,
                    icon: LucideIcons.maximize2,
                    label: 'Inspect Waves',
                    onPressed: () => onInspect!(plan),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WaveSection extends StatelessWidget {
  const _WaveSection({required this.wave});

  final PlanWave wave;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: metrics.sp16,
        vertical: metrics.sp8 + metrics.sp4 / 2,
      ),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.borderSubtle)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Wave ${wave.wave}',
                style: typo.uiLabel.copyWith(color: colors.textPrimary),
              ),
              SizedBox(width: metrics.sp8),
              WafaChip(
                label: wave.parallel ? 'parallel' : 'sequential',
                tone: wave.parallel ? WafaChipTone.sky : WafaChipTone.neutral,
              ),
              SizedBox(width: metrics.sp8),
              Text('${wave.tasks.length} tasks', style: typo.micro),
            ],
          ),
          SizedBox(height: metrics.sp8),
          for (final task in wave.tasks)
            Padding(
              padding: EdgeInsets.only(bottom: metrics.sp4 + metrics.sp4 / 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.only(top: metrics.sp4 / 2),
                    child: Icon(
                      LucideIcons.circleDot,
                      size: metrics.iconSm,
                      color: colors.accentSky,
                    ),
                  ),
                  SizedBox(width: metrics.sp8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            WafaChip(label: task.role),
                            SizedBox(width: metrics.sp8),
                            Expanded(
                              child: Text(
                                task.title,
                                style: typo.small.copyWith(
                                  color: colors.textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        if (task.dependsOn.isNotEmpty ||
                            task.handoffContract.isNotEmpty) ...[
                          SizedBox(height: metrics.sp4 / 2),
                          Wrap(
                            spacing: metrics.sp4,
                            runSpacing: metrics.sp4,
                            children: [
                              for (final dep in task.dependsOn)
                                WafaChip(
                                  label: 'after $dep',
                                  tone: WafaChipTone.amber,
                                ),
                              if (task.handoffContract.isNotEmpty)
                                WafaChip(
                                  label: '↦ ${task.handoffContract}',
                                  tone: WafaChipTone.success,
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
