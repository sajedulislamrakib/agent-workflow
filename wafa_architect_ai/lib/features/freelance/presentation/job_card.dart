import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/wafa_button.dart';
import '../../../core/widgets/wafa_chip.dart';
import '../domain/upwork_job_models.dart';

/// One ranked job opportunity card: budget economics, client trust,
/// freshness, and Connects cost — everything needed to decide whether
/// spending Connects is justified (intent: Connects-saving pipeline).
class JobCard extends StatelessWidget {
  const JobCard({super.key, required this.job, required this.onDraft});

  final UpworkJob job;
  final VoidCallback onDraft;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Container(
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  job.title,
                  style: typo.bodyMedium.copyWith(color: colors.textPrimary),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              SizedBox(width: metrics.sp8),
              WafaChip(label: job.source.label, tone: WafaChipTone.sky),
              if (job.clientPaymentVerified) ...[
                SizedBox(width: metrics.sp8),
                const WafaChip(
                  label: 'Payment verified',
                  tone: WafaChipTone.success,
                ),
              ],
            ],
          ),
          SizedBox(height: metrics.sp4),
          Text(
            job.description,
            style: typo.small.copyWith(color: colors.textSecondary),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: metrics.sp12),
          Wrap(
            spacing: metrics.sp16,
            runSpacing: metrics.sp4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _MetaItem(
                icon: LucideIcons.dollarSign,
                text: job.budgetMaxUsd == null
                    ? 'Budget not in email — open to verify'
                    : job.budget,
                color: colors.accentAmber,
              ),
              _MetaItem(
                icon: LucideIcons.clock,
                text: _postedAgo(job.postedAt),
                color: colors.textMuted,
              ),
              if (job.connectsCost != null)
                _MetaItem(
                  icon: LucideIcons.zap,
                  text: '${job.connectsCost} Connects to apply',
                  color: colors.textSecondary,
                ),
            ],
          ),
          SizedBox(height: metrics.sp12),
          Row(
            children: [
              const Spacer(),
              WafaButton(
                label: 'Draft cover letter',
                icon: LucideIcons.fileText,
                onPressed: onDraft,
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _postedAgo(DateTime postedAt) {
    final diff = DateTime.now().difference(postedAt);
    if (diff.inMinutes < 60) return 'Posted ${diff.inMinutes}m ago';
    if (diff.inHours < 24) return 'Posted ${diff.inHours}h ago';
    return 'Posted ${diff.inDays}d ago';
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({
    required this.icon,
    required this.text,
    required this.color,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: metrics.iconSm, color: color),
        SizedBox(width: metrics.sp4),
        Text(text, style: typo.uiLabel.copyWith(color: color)),
      ],
    );
  }
}
