import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../features/engine/domain/tool_activity.dart';
import '../theme/wafa_theme.dart';

/// Live tool execution badge supporting queued, running (soft pulse), done, and failed states.
class WafaToolBadge extends StatefulWidget {
  const WafaToolBadge({
    super.key,
    required this.activity,
    this.onOpenFile,
    this.onToggleDetails,
    this.detailsOpen = false,
  });

  final ToolActivity activity;
  final void Function(String workspaceId, String filePath)? onOpenFile;
  final void Function(String toolId)? onToggleDetails;
  final bool detailsOpen;

  @override
  State<WafaToolBadge> createState() => _WafaToolBadgeState();
}

class _WafaToolBadgeState extends State<WafaToolBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseOpacity;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _pulseOpacity = Tween<double>(begin: 1.0, end: 0.6).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant WafaToolBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activity.status != widget.activity.status) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (widget.activity.status == ToolStatus.running && !reduceMotion) {
      if (!_pulseController.isAnimating) {
        _pulseController.repeat(reverse: true);
      }
    } else {
      _pulseController.stop();
      _pulseController.value = 0;
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  IconData _kindIcon(ToolKind kind) {
    return switch (kind) {
      ToolKind.rag => LucideIcons.search,
      ToolKind.web => LucideIcons.globe,
      ToolKind.shell => LucideIcons.terminal,
      ToolKind.read || ToolKind.write => LucideIcons.fileCode2,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final activity = widget.activity;

    final (bg, border, textColor, iconColor) = switch (activity.status) {
      ToolStatus.queued => (
          colors.bgElevated,
          colors.borderSubtle,
          colors.textMuted,
          colors.textMuted,
        ),
      ToolStatus.running => (
          colors.tintFill(colors.accentSky),
          colors.tintBorder(colors.accentSky),
          colors.accentSky,
          colors.accentSky,
        ),
      ToolStatus.done => (
          colors.tintFill(colors.statusSuccess),
          colors.tintBorder(colors.statusSuccess),
          colors.textPrimary,
          colors.statusSuccess,
        ),
      ToolStatus.failed => (
          colors.tintFill(colors.statusError),
          colors.tintBorder(colors.statusError),
          colors.statusError,
          colors.statusError,
        ),
    };

    final statusIcon = switch (activity.status) {
      ToolStatus.queued => Icon(
          LucideIcons.clock,
          size: metrics.iconSm,
          color: iconColor,
        ),
      ToolStatus.running => _SpinningLoaderIcon(
          size: metrics.iconSm,
          color: iconColor,
        ),
      ToolStatus.done => Icon(
          LucideIcons.checkCircle2,
          size: metrics.iconSm,
          color: iconColor,
        ),
      ToolStatus.failed => Icon(
          LucideIcons.alertCircle,
          size: metrics.iconSm,
          color: iconColor,
        ),
    };

    final hasClickableFile =
        activity.filePath != null && widget.onOpenFile != null;

    final badgeContent = AnimatedContainer(
      duration: metrics.motionOrZero(context, metrics.motionStandard),
      curve: Curves.easeOut,
      padding: EdgeInsets.symmetric(
        horizontal: metrics.sp8 + metrics.sp4 / 2,
        vertical: metrics.sp4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(metrics.radiusSmall),
        border: Border.all(color: border, width: metrics.borderWidth),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          statusIcon,
          SizedBox(width: metrics.sp8),
          Icon(
            _kindIcon(activity.kind),
            size: metrics.iconSm,
            color: iconColor.withValues(alpha: 0.85),
          ),
          SizedBox(width: metrics.sp8),
          if (hasClickableFile)
            Flexible(
              child: Tooltip(
                message: 'Open ${activity.filePath} in Inspector',
                child: InkWell(
                  onTap: () => widget.onOpenFile!(
                    activity.workspaceId ?? 'ws-wafa-architect',
                    activity.filePath!,
                  ),
                  child: Text(
                    activity.label,
                    style: typo.micro.copyWith(
                      color: colors.textPrimary,
                      decoration: TextDecoration.underline,
                      decorationColor: colors.accentSky.withValues(alpha: 0.45),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            )
          else
            Flexible(
              child: Text(
                activity.label,
                style: typo.micro.copyWith(color: textColor),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          if (activity.durationLabel != null) ...[
            SizedBox(width: metrics.sp8),
            Text(
              activity.durationLabel!,
              style: typo.micro.copyWith(
                color: colors.textMuted,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
          if (activity.status == ToolStatus.failed &&
              activity.errorDetails != null &&
              widget.onToggleDetails != null) ...[
            SizedBox(width: metrics.sp8),
            InkWell(
              onTap: () => widget.onToggleDetails!(activity.id),
              child: Text(
                widget.detailsOpen ? 'Hide details' : 'Details',
                style: typo.micro.copyWith(
                  color: colors.statusError,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ],
      ),
    );

    if (activity.status == ToolStatus.running) {
      return FadeTransition(
        opacity: _pulseOpacity,
        child: badgeContent,
      );
    }
    return badgeContent;
  }
}

class _SpinningLoaderIcon extends StatefulWidget {
  const _SpinningLoaderIcon({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  State<_SpinningLoaderIcon> createState() => _SpinningLoaderIconState();
}

class _SpinningLoaderIconState extends State<_SpinningLoaderIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _controller,
      child: Icon(
        LucideIcons.loader2,
        size: widget.size,
        color: widget.color,
      ),
    );
  }
}
