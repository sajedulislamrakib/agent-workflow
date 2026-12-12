import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../application/backlog_controller.dart';
import '../domain/agile_models.dart';

/// Section label for the sprint queue Kanban columns.
class BacklogSectionHeader extends StatelessWidget {
  const BacklogSectionHeader({
    super.key,
    required this.icon,
    required this.label,
    required this.count,
  });

  final IconData icon;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Padding(
      padding: EdgeInsets.only(bottom: metrics.sp8, top: metrics.sp4),
      child: Row(
        children: [
          Icon(icon, size: metrics.iconSm, color: colors.textMuted),
          SizedBox(width: metrics.sp8),
          Text(label, style: typo.sectionLabel),
          SizedBox(width: metrics.sp8),
          Text('$count', style: typo.micro.copyWith(color: colors.textMuted)),
        ],
      ),
    );
  }
}

/// A single row/card in the sequential sprint queue.
class BacklogItemRow extends ConsumerStatefulWidget {
  const BacklogItemRow({super.key, required this.item, required this.busy});

  final BacklogItem item;
  final bool busy;

  @override
  ConsumerState<BacklogItemRow> createState() => _BacklogItemRowState();
}

class _BacklogItemRowState extends ConsumerState<BacklogItemRow> {
  bool _expanded = false;

  static const List<BacklogPriority> _cycle = [
    BacklogPriority.high,
    BacklogPriority.medium,
    BacklogPriority.low,
  ];

  WafaChipTone get _statusTone => switch (widget.item.status) {
        BacklogStatus.queued => WafaChipTone.neutral,
        BacklogStatus.inProgress => WafaChipTone.sky,
        BacklogStatus.completed => WafaChipTone.success,
        BacklogStatus.failed => WafaChipTone.error,
      };

  WafaChipTone get _priorityTone => switch (widget.item.priority) {
        BacklogPriority.high => WafaChipTone.amber,
        BacklogPriority.medium => WafaChipTone.sky,
        BacklogPriority.low => WafaChipTone.neutral,
      };

  void _cyclePriority() {
    final idx = _cycle.indexOf(widget.item.priority);
    final next = _cycle[(idx + 1) % _cycle.length];
    ref
        .read(backlogControllerProvider.notifier)
        .updatePriority(widget.item.id, next);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final item = widget.item;
    final canExpand = item.status.isTerminal &&
        (item.summary.isNotEmpty || item.requirements.isNotEmpty);

    return Container(
      padding: EdgeInsets.all(metrics.sp12),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(metrics.radiusMedium),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                switch (item.status) {
                  BacklogStatus.inProgress => LucideIcons.loader2,
                  BacklogStatus.completed => LucideIcons.checkCircle2,
                  BacklogStatus.failed => LucideIcons.alertCircle,
                  BacklogStatus.queued => LucideIcons.circle,
                },
                size: metrics.iconSm,
                color: switch (item.status) {
                  BacklogStatus.inProgress => colors.accentSky,
                  BacklogStatus.completed => colors.statusSuccess,
                  BacklogStatus.failed => colors.statusError,
                  BacklogStatus.queued => colors.textMuted,
                },
              ),
              SizedBox(width: metrics.sp8),
              Expanded(
                child: Text(
                  item.title,
                  style: typo.uiLabel.copyWith(color: colors.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              SizedBox(width: metrics.sp8),
              WafaChip(label: item.status.label, tone: _statusTone),
              SizedBox(width: metrics.sp4 + metrics.sp4 / 2),
              WafaChip(
                label: item.priority.label,
                tone: _priorityTone,
                onTap: item.status.isQueued ? _cyclePriority : null,
              ),
              if (item.status.isQueued) ...[
                SizedBox(width: metrics.sp4),
                WafaButton(
                  variant: WafaButtonVariant.icon,
                  compact: true,
                  icon: LucideIcons.trash2,
                  tooltip: 'Remove queued feature',
                  semanticLabel: 'Remove ${item.title}',
                  foregroundOverride: colors.statusError,
                  onPressed: widget.busy
                      ? null
                      : () => ref
                          .read(backlogControllerProvider.notifier)
                          .removeItem(item.id),
                ),
              ] else if (canExpand) ...[
                SizedBox(width: metrics.sp4),
                WafaButton(
                  variant: WafaButtonVariant.icon,
                  compact: true,
                  icon: _expanded
                      ? LucideIcons.chevronDown
                      : LucideIcons.chevronRight,
                  tooltip: _expanded ? 'Hide summary' : 'Show summary',
                  semanticLabel: 'Toggle summary for ${item.title}',
                  onPressed: () => setState(() => _expanded = !_expanded),
                ),
              ],
            ],
          ),
          SizedBox(height: metrics.sp4 + metrics.sp4 / 2),
          Row(
            children: [
              WafaChip(label: item.executionMode.label),
              SizedBox(width: metrics.sp8),
              Expanded(
                child: Text(
                  item.requirements,
                  style: typo.micro,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          if (_expanded && canExpand) ...[
            SizedBox(height: metrics.sp8),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(metrics.sp8 + metrics.sp4 / 2),
              decoration: BoxDecoration(
                color: colors.bgElevated,
                borderRadius: BorderRadius.circular(metrics.radiusSmall),
                border: Border.all(color: colors.borderSubtle),
              ),
              child: Text(
                item.summary.isNotEmpty ? item.summary : item.requirements,
                style: typo.small.copyWith(color: colors.textSecondary),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
