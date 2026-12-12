import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../engine/domain/tool_activity.dart';

/// Collapsible live tool execution timeline. While running it shows a
/// live status line ("Debugger · qwen2.5-coder:7b — Reading lib/main.dart")
/// and elapsed time; when all tools finish it collapses to
/// "Used N tools in Xs" (or the handler-provided [summary]).
class ActivityTimeline extends StatefulWidget {
  const ActivityTimeline({
    super.key,
    required this.activities,
    this.summary,
    this.liveStatus,
    this.defaultExpanded = false,
    required this.onOpenFile,
    this.onRetryTool,
  });

  final List<ToolActivity> activities;

  /// Final summary override (e.g. "Used 3 tools"). Ignored while running.
  final String? summary;

  /// Live routing/status line from command/model/thinking handlers
  /// (e.g. "/debug · Debugger", "Supervisor · qwen2.5-coder:7b (High)").
  final String? liveStatus;

  final bool defaultExpanded;
  final void Function(String workspaceId, String filePath) onOpenFile;
  final ValueChanged<String>? onRetryTool;

  @override
  State<ActivityTimeline> createState() => _ActivityTimelineState();
}

class _ActivityTimelineState extends State<ActivityTimeline> {
  late bool _expanded;
  String? _openErrorId;

  /// Wall-clock start of the current running stretch, for the elapsed
  /// "· 12s" suffix. Reset whenever the timeline goes idle.
  DateTime? _runStartedAt;
  Timer? _tickTimer;

  bool get _hasRunning => widget.activities.any(
    (a) => a.status == ToolStatus.running || a.status == ToolStatus.queued,
  );

  bool get _hasFailed =>
      widget.activities.any((a) => a.status == ToolStatus.failed);

  /// The currently running tool (running wins over queued), if any.
  ToolActivity? get _runningTool {
    for (final a in widget.activities) {
      if (a.status == ToolStatus.running) return a;
    }
    for (final a in widget.activities) {
      if (a.status == ToolStatus.queued) return a;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _expanded = widget.defaultExpanded || _hasRunning || _hasFailed;
    _runStartedAt = _hasRunning ? DateTime.now() : null;
    _startTickIfNeeded();
    for (final a in widget.activities) {
      if (a.status == ToolStatus.failed) {
        _openErrorId = a.id;
        break;
      }
    }
  }

  void _startTickIfNeeded() {
    _tickTimer?.cancel();
    if (!_hasRunning) return;
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    super.dispose();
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
    if (_hasRunning && _runStartedAt == null) {
      _runStartedAt = DateTime.now();
    } else if (!_hasRunning) {
      _runStartedAt = null;
    }
    _startTickIfNeeded();
    if (_hasFailed && _openErrorId == null) {
      for (final a in widget.activities) {
        if (a.status == ToolStatus.failed) {
          _openErrorId = a.id;
          break;
        }
      }
    }
  }

  /// Live summary line while running. Precedence:
  /// failed > running tool ("Role — ToolLabel") > queued tool >
  /// handler [ActivityTimeline.liveStatus] > generic "Working…".
  /// Appends elapsed "· Ns" while running.
  String _liveSummary() {
    if (_hasFailed) {
      return 'Tool execution interrupted (${widget.activities.length} steps)';
    }
    final running = _runningTool;
    final status = widget.liveStatus;
    final String base;
    if (running != null && status != null && status.isNotEmpty) {
      base = '$status — ${running.label}';
    } else if (running != null) {
      base = running.label;
    } else if (status != null && status.isNotEmpty) {
      base = status;
    } else {
      base = 'Working…';
    }
    final started = _runStartedAt;
    if (started == null) return base;
    final secs = DateTime.now().difference(started).inSeconds;
    return secs > 0 ? '$base · ${secs}s' : base;
  }

  /// Final (idle) summary: explicit override, else tool count (+duration
  /// when every tool finished with one).
  String _finalSummary() {
    if (widget.summary != null && widget.summary!.isNotEmpty) {
      return widget.summary!;
    }
    final n = widget.activities.length;
    final toolWord = n == 1 ? 'tool' : 'tools';
    final totalSecs = widget.activities.fold<double>(0, (acc, a) {
      final label = a.durationLabel;
      if (label == null || label.isEmpty) return acc;
      final parsed = double.tryParse(label.replaceAll('s', ''));
      return parsed == null ? acc : acc + parsed;
    });
    final allHaveDuration = widget.activities.every(
      (a) =>
          a.durationLabel != null &&
          a.durationLabel!.isNotEmpty &&
          double.tryParse(a.durationLabel!.replaceAll('s', '')) != null,
    );
    if (allHaveDuration && totalSecs > 0) {
      return 'Used $n $toolWord in ${totalSecs.toStringAsFixed(1)}s';
    }
    return 'Used $n $toolWord';
  }

  @override
  Widget build(BuildContext context) {
    if (widget.activities.isEmpty) return const SizedBox.shrink();

    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    final showLive = _hasRunning || _hasFailed;
    final computedSummary = showLive ? _liveSummary() : _finalSummary();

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
                        borderRadius: BorderRadius.circular(
                          metrics.radiusSmall,
                        ),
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
