import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../chat/domain/chat_models.dart';
import '../domain/orchestrator_models.dart';

/// Interactive Approve / Reject safety card for an `approval_required` gate.
class ApprovalSafetyCard extends StatelessWidget {
  const ApprovalSafetyCard({
    super.key,
    required this.item,
    required this.onResolve,
    this.busy = false,
  });

  final ApprovalItem item;
  final void Function(ApprovalItem item, bool approved) onResolve;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Container(
      margin: EdgeInsets.only(top: metrics.sp8),
      padding: EdgeInsets.all(metrics.sp12),
      decoration: BoxDecoration(
        color: colors.tintFill(colors.accentAmber),
        borderRadius: BorderRadius.circular(metrics.radiusMedium),
        border: Border.all(color: colors.tintBorder(colors.accentAmber)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                LucideIcons.shieldAlert,
                size: metrics.iconSm,
                color: colors.accentAmber,
              ),
              SizedBox(width: metrics.sp8),
              Text(
                'Approval required · ${item.actionLabel}',
                style: typo.uiLabel.copyWith(color: colors.accentAmber),
              ),
            ],
          ),
          SizedBox(height: metrics.sp8),
          Text(
            item.target,
            style: typo.codeSmall.copyWith(color: colors.textPrimary),
          ),
          if (item.reason.isNotEmpty) ...[
            SizedBox(height: metrics.sp4),
            Text(item.reason, style: typo.small),
          ],
          SizedBox(height: metrics.sp12),
          Row(
            children: [
              WafaButton(
                variant: WafaButtonVariant.primary,
                compact: true,
                icon: LucideIcons.check,
                label: 'Approve',
                onPressed: busy ? null : () => onResolve(item, true),
              ),
              SizedBox(width: metrics.sp8),
              WafaButton(
                variant: WafaButtonVariant.secondary,
                compact: true,
                icon: LucideIcons.x,
                label: 'Reject',
                foregroundOverride: colors.statusError,
                borderColorOverride: colors.tintBorder(colors.statusError),
                onPressed: busy ? null : () => onResolve(item, false),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Live agent-to-agent connector chip for a `handoff_triggered` event.
class HandoffConnectorChip extends StatelessWidget {
  const HandoffConnectorChip({super.key, required this.handoff});

  final HandoffInfo handoff;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Tooltip(
      message: handoff.contextSummary.isEmpty
          ? handoff.label
          : '${handoff.label} · ${handoff.contextSummary}',
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: metrics.sp8,
          vertical: metrics.sp4,
        ),
        decoration: BoxDecoration(
          color: colors.bgSurface,
          borderRadius: BorderRadius.circular(metrics.radiusSmall),
          border: Border.all(color: colors.borderSubtle),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              handoff.fromRole,
              style: typo.micro.copyWith(color: colors.textPrimary),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: metrics.sp4),
              child: Icon(
                LucideIcons.moveRight,
                size: metrics.sp12,
                color: colors.accentSky,
              ),
            ),
            Text(
              handoff.toRole,
              style: typo.micro.copyWith(color: colors.textPrimary),
            ),
          ],
        ),
      ),
    );
  }
}

/// Safety warning banner for a `guardrail_triggered` event.
class GuardrailBanner extends StatelessWidget {
  const GuardrailBanner({super.key, required this.guardrail});

  final GuardrailInfo guardrail;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Container(
      margin: EdgeInsets.only(top: metrics.sp8),
      padding: EdgeInsets.symmetric(
        horizontal: metrics.sp12,
        vertical: metrics.sp8,
      ),
      decoration: BoxDecoration(
        color: colors.tintFill(colors.accentAmber),
        borderRadius: BorderRadius.circular(metrics.radiusSmall),
        border: Border.all(color: colors.tintBorder(colors.accentAmber)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LucideIcons.shieldCheck, size: metrics.iconSm, color: colors.accentAmber),
          SizedBox(width: metrics.sp8),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${guardrail.rule}: ',
                    style: typo.small.copyWith(
                      color: colors.accentAmber,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  TextSpan(
                    text: guardrail.detail,
                    style: typo.small.copyWith(color: colors.textPrimary),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
