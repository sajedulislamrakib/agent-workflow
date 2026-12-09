import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../engine/domain/tool_activity.dart';

/// Collapsible live tool execution timeline collapsing to "Used N tools in Xs".
class ActivityTimeline extends StatefulWidget {
  const ActivityTimeline({
    super.key,
    required this.activities,
    this.summary,
    this.defaultExpanded = false,
    required this.onOpenFile,
    this.onRetryTool,
  });

  final List<ToolActivity> activities;
  final String? summary;
  final bool defaultExpanded;
  final void Function(String workspaceId, String filePath) onOpenFile;
  final ValueChanged<String>? onRetryTool;

  @override
  State<ActivityTimeline> createState() => _ActivityTimelineState();
}

class _ActivityTimelineState extends State<ActivityTimeline> {
  late bool _expanded;
  String? _openErrorId;

  bool get _hasRunning => widget.activities.any(
        (a) => a.status == ToolStatus.running || a.status == ToolStatus.queued,
      );

  bool get _hasFailed =>
      widget.activities.any((a) => a.status == ToolStatus.failed);

  @override
  void initState() {
    super.initState();
    _expanded = widget.defaultExpanded || _hasRunning || _hasFailed;
    for (final a in widget.activities) {
      if (a.status == ToolStatus.failed) {
        _openErrorId = a.id;
        break;
      }
    }
  }

  @override
  void didUpdateWidget(covariant ActivityTimeline oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_hasRunning || _hasFailed) {
      _expanded = true;
    } else if (oldWidget.activities.any(
          (a) =>
              a.status == ToolStatus.running || a.status == ToolStatus.queued,
        ) &&
        !_hasRunning &&
        !widget.defaultExpanded) {
      _expanded = false;
    }
    if (_hasFailed && _openErrorId == null) {
      for (final a in widget.activities) {
        if (a.status == ToolStatus.failed) {
          _openErrorId = a.id;
          break;
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.activities.isEmpty) return const SizedBox.shrink();

    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    final computedSummary = widget.summary ??
        (_hasRunning
            ? 'Working...'
            : _hasFailed
                ? 'Tool execution interrupted (${widget.activities.length} steps)'
                : 'Used ${widget.activities.length} tools');

    final summaryColor = _hasRunning
        ? colors.accentSky
        : _hasFailed
            ? colors.statusError
            : colors.textSecondary;

    final failedOpenTools = widget.activities.where(
      (a) =>
          a.status == ToolStatus.failed &&
          a.errorDetails != null &&
          _openErrorId == a.id,
    );

    return Container(
      margin: EdgeInsets.only(bottom: metrics.sp12),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(metrics.radiusMedium),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(metrics.radiusMedium),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: metrics.sp12,
                vertical: metrics.sp8,
              ),
              child: Row(
                children: [
                  Icon(
                    _expanded
                        ? LucideIcons.chevronDown
                        : LucideIcons.chevronRight,
                    size: metrics.iconSm,
                    color: colors.textMuted,
                  ),
                  SizedBox(width: metrics.sp8),
                  Icon(
                    _hasRunning ? LucideIcons.loader2 : LucideIcons.wrench,
                    size: metrics.iconSm,
                    color: _hasRunning
                        ? colors.accentSky
                        : _hasFailed
                            ? colors.statusError
                            : colors.statusSuccess,
                  ),
                  SizedBox(width: metrics.sp8),
                  Expanded(
                    child: Text(
                      computedSummary,
                      style: typo.uiLabel.copyWith(color: summaryColor),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  SizedBox(width: metrics.sp8),
                  Text(
                    _expanded ? 'Collapse' : 'Inspect steps',
                    style: typo.micro.copyWith(color: colors.textMuted),
                  ),
                ],
              ),
            ),
          ),
          if (_expanded)
            Container(
              padding: EdgeInsets.all(metrics.sp12),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: colors.borderSubtle,
                    width: metrics.borderWidth,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: metrics.sp8,
                    runSpacing: metrics.sp8,
                    children: [
                      for (final activity in widget.activities)
                        WafaToolBadge(
                          activity: activity,
                          onOpenFile: widget.onOpenFile,
                          detailsOpen: _openErrorId == activity.id,
                          onToggleDetails: (id) {
                            setState(() {
                              _openErrorId = _openErrorId == id ? null : id;
                            });
                          },
                        ),
                    ],
                  ),
                  for (final failed in failedOpenTools) ...[
                    SizedBox(height: metrics.sp8),
                    Container(
                      padding: EdgeInsets.all(metrics.sp12),
                      decoration: BoxDecoration(
                        color: colors.tintFill(colors.statusError),
                        borderRadius: BorderRadius.circular(metrics.radiusSmall),
                        border: Border.all(
                          color: colors.tintBorder(colors.statusError),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${failed.label} failed',
                                  style: typo.uiLabel.copyWith(
                                    color: colors.statusError,
                                  ),
                                ),
                                SizedBox(height: metrics.sp4),
                                Text(
                                  failed.errorDetails!,
                                  style: typo.codeSmall.copyWith(
                                    color: colors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (widget.onRetryTool != null) ...[
                            SizedBox(width: metrics.sp12),
                            WafaButton(
                              variant: WafaButtonVariant.secondary,
                              compact: true,
                              icon: LucideIcons.rotateCcw,
                              label: 'Retry',
                              onPressed: () => widget.onRetryTool!(failed.id),
                            ),
                          ],
                        ],
                      ),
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
