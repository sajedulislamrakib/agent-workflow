import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../domain/chat_models.dart';

/// One collapsible Blueprint phase row with its status icon and task checklist.
class BlueprintPhaseSection extends StatelessWidget {
  const BlueprintPhaseSection({
    super.key,
    required this.phase,
    required this.expanded,
    required this.onToggle,
  });

  final BlueprintPhase phase;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    final completedCount = phase.items.where((i) => i.done).length;
    final statusIcon = switch (phase.status) {
      PhaseStatus.done => Icon(
        LucideIcons.checkCircle2,
        size: metrics.iconMd,
        color: colors.statusSuccess,
      ),
      PhaseStatus.running => Icon(
        LucideIcons.loader2,
        size: metrics.iconMd,
        color: colors.accentSky,
      ),
      PhaseStatus.pending => Icon(
        LucideIcons.circle,
        size: metrics.iconMd,
        color: colors.textMuted,
      ),
    };

    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.borderSubtle)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onToggle,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: metrics.sp16,
                vertical: metrics.sp8 + metrics.sp4 / 2,
              ),
              child: Row(
                children: [
                  Icon(
                    expanded
                        ? LucideIcons.chevronDown
                        : LucideIcons.chevronRight,
                    size: metrics.iconSm,
                    color: colors.textMuted,
                  ),
                  SizedBox(width: metrics.sp8),
                  statusIcon,
                  SizedBox(width: metrics.sp8),
                  Expanded(
                    child: Text(
                      'Phase ${phase.number} · ${phase.title}',
                      style: typo.bodyMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  SizedBox(width: metrics.sp12),
                  Text(
                    '$completedCount/${phase.items.length} tasks',
                    style: typo.micro.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  SizedBox(width: metrics.sp12),
                  Text(
                    '${phase.fileCount} files',
                    style: typo.micro.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (expanded)
            Container(
              color: colors.bgSurface.withValues(alpha: 0.6),
              padding: EdgeInsets.fromLTRB(
                metrics.sp32 + metrics.sp12,
                metrics.sp8 + metrics.sp4 / 2,
                metrics.sp16,
                metrics.sp8 + metrics.sp4 / 2,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < phase.items.length; i++) ...[
                    if (i > 0) SizedBox(height: metrics.sp4 + metrics.sp4 / 2),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: EdgeInsets.only(top: metrics.sp4 / 2),
                          child: Icon(
                            phase.items[i].done
                                ? LucideIcons.checkCircle2
                                : LucideIcons.circle,
                            size: metrics.iconSm,
                            color: phase.items[i].done
                                ? colors.statusSuccess
                                : colors.textMuted,
                          ),
                        ),
                        SizedBox(width: metrics.sp8),
                        Expanded(
                          child: Text(
                            phase.items[i].label,
                            style: typo.small.copyWith(
                              color: phase.items[i].done
                                  ? colors.textSecondary
                                  : colors.textPrimary,
                            ),
                          ),
                        ),
                      ],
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
