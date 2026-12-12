import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/google_workspace_models.dart';
import 'mail_approval_card.dart';

/// Important-mail hero card: the single sky-accent surface of the brief.
///
/// Triage still loading shows a quiet skeleton line (never "All clear");
/// an empty triage collapses to a compact all-clear line.
class ImportantMailHero extends StatelessWidget {
  const ImportantMailHero({
    super.key,
    required this.triage,
    required this.approvalMailId,
    required this.approvalBody,
    required this.onDraft,
    required this.onConfirmApproval,
    required this.onRejectApproval,
  });

  final InboxTriage? triage;
  final String? approvalMailId;
  final String? approvalBody;
  final ValueChanged<TriagedMail> onDraft;
  final Future<bool> Function({
    required String to,
    required String subject,
    required String body,
  })
  onConfirmApproval;
  final VoidCallback onRejectApproval;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final current = triage;

    if (current == null) {
      return Container(
        padding: EdgeInsets.all(metrics.sp16),
        decoration: BoxDecoration(
          color: colors.bgElevated,
          borderRadius: BorderRadius.circular(metrics.radiusMedium),
          border: Border.all(color: colors.borderSubtle),
        ),
        child: Row(
          children: [
            Icon(
              LucideIcons.mailCheck,
              size: metrics.iconMd,
              color: colors.accentSky,
            ),
            SizedBox(width: metrics.sp12),
            Expanded(child: WafaSkeletonLine(width: metrics.sp24 * 8)),
          ],
        ),
      );
    }

    if (current.important.isEmpty) {
      return Container(
        padding: EdgeInsets.symmetric(
          horizontal: metrics.sp16,
          vertical: metrics.sp12,
        ),
        decoration: BoxDecoration(
          color: colors.bgElevated,
          borderRadius: BorderRadius.circular(metrics.radiusMedium),
          border: Border.all(color: colors.borderSubtle),
        ),
        child: Row(
          children: [
            Icon(
              LucideIcons.checkCircle2,
              size: metrics.iconMd,
              color: colors.statusSuccess,
            ),
            SizedBox(width: metrics.sp12),
            Expanded(
              child: Text(
                'All clear — nothing important right now. '
                '${current.other.length} other unread.',
                style: typo.small.copyWith(color: colors.textSecondary),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: EdgeInsets.all(metrics.sp16),
      decoration: BoxDecoration(
        color: colors.tintFill(colors.accentSky),
        borderRadius: BorderRadius.circular(metrics.radiusMedium),
        border: Border.all(color: colors.tintBorder(colors.accentSky)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                LucideIcons.mailCheck,
                size: metrics.iconMd,
                color: colors.accentSky,
              ),
              SizedBox(width: metrics.sp8),
              Text(
                'Important mail (${current.important.length})',
                style: typo.uiLabel.copyWith(color: colors.textPrimary),
              ),
              const Spacer(),
              Text(
                '${current.other.length} other unread',
                style: typo.micro.copyWith(color: colors.textMuted),
              ),
            ],
          ),
          SizedBox(height: metrics.sp12),
          for (final mail in current.important) ...[
            _triageMailRow(context, mail),
            SizedBox(height: metrics.sp8),
          ],
        ],
      ),
    );
  }

  Widget _triageMailRow(BuildContext context, TriagedMail mail) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Container(
      padding: EdgeInsets.all(metrics.sp12),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(metrics.radiusSmall),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            mail.subject,
            style: typo.bodyMedium.copyWith(color: colors.textPrimary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: metrics.sp4),
          Text(
            mail.from,
            style: typo.micro.copyWith(color: colors.textMuted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (mail.snippet.isNotEmpty) ...[
            SizedBox(height: metrics.sp4),
            Text(
              mail.snippet,
              style: typo.small.copyWith(color: colors.textSecondary),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          SizedBox(height: metrics.sp8),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: metrics.sp4,
                  runSpacing: metrics.sp4,
                  children: [
                    for (final reason in mail.reasons)
                      WafaChip(label: reason, tone: WafaChipTone.sky),
                  ],
                ),
              ),
              SizedBox(width: metrics.sp8),
              WafaButton(
                label: 'Draft reply',
                icon: LucideIcons.fileText,
                compact: true,
                semanticLabel: 'Draft a reply to ${mail.subject}',
                onPressed: () => onDraft(mail),
              ),
            ],
          ),
          if (approvalMailId == mail.id && approvalBody != null) ...[
            SizedBox(height: metrics.sp12),
            MailApprovalCard(
              initialTo: mail.from,
              initialSubject: mail.subject.startsWith('Re:')
                  ? mail.subject
                  : 'Re: ${mail.subject}',
              initialBody: approvalBody!,
              onConfirm: onConfirmApproval,
              onReject: onRejectApproval,
            ),
          ],
        ],
      ),
    );
  }
}

/// One tappable brief stat card (unread / important / next event).
class BriefStatCard extends StatelessWidget {
  const BriefStatCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.detail,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Semantics(
      button: true,
      label: '$label: $value',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(metrics.radiusMedium),
        child: Container(
          padding: EdgeInsets.all(metrics.sp16),
          decoration: BoxDecoration(
            color: colors.bgElevated,
            borderRadius: BorderRadius.circular(metrics.radiusMedium),
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: metrics.iconSm, color: colors.accentSky),
                  SizedBox(width: metrics.sp8),
                  Expanded(
                    child: Text(
                      label,
                      style: typo.sectionLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              SizedBox(height: metrics.sp8),
              Text(
                value,
                style: typo.title.copyWith(color: colors.textPrimary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              SizedBox(height: metrics.sp4),
              Text(
                detail,
                style: typo.micro.copyWith(color: colors.textMuted),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
