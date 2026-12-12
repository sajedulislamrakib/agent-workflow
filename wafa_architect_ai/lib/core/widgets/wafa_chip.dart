import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/wafa_theme.dart';

enum WafaChipTone { neutral, sky, amber, success, error }

/// Compact pill chip for stack tags, status labels, quick actions, and attached context.
class WafaChip extends StatefulWidget {
  const WafaChip({
    super.key,
    required this.label,
    this.tone = WafaChipTone.neutral,
    this.onTap,
    this.onRemove,
  });

  final String label;
  final WafaChipTone tone;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  @override
  State<WafaChip> createState() => _WafaChipState();
}

class _WafaChipState extends State<WafaChip> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    final (bg, fg, border) = switch (widget.tone) {
      WafaChipTone.neutral => (
        colors.bgElevated,
        colors.textSecondary,
        colors.borderSubtle,
      ),
      WafaChipTone.sky => (
        colors.tintFill(colors.accentSky),
        colors.accentSky,
        colors.tintBorder(colors.accentSky),
      ),
      WafaChipTone.amber => (
        colors.tintFill(colors.accentAmber),
        colors.accentAmber,
        colors.tintBorder(colors.accentAmber),
      ),
      WafaChipTone.success => (
        colors.tintFill(colors.statusSuccess),
        colors.statusSuccess,
        colors.tintBorder(colors.statusSuccess),
      ),
      WafaChipTone.error => (
        colors.tintFill(colors.statusError),
        colors.statusError,
        colors.tintBorder(colors.statusError),
      ),
    };

    final interactive = widget.onTap != null;
    final resolvedBg = interactive && _hovered ? colors.bgHover : bg;
    final resolvedFg = interactive && _hovered ? colors.textPrimary : fg;
    final resolvedBorder = _focused
        ? colors.accentSky
        : interactive && _hovered
        ? colors.borderStrong
        : border;

    final horizontalPad = interactive
        ? metrics.sp8
        : metrics.sp4 + metrics.sp4 / 2;
    final verticalPad = metrics.sp4 / 2;

    final chipBody = AnimatedContainer(
      duration: metrics.motionOrZero(context, metrics.motionStandard),
      curve: Curves.easeOut,
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPad,
        vertical: verticalPad,
      ),
      decoration: BoxDecoration(
        color: resolvedBg,
        borderRadius: BorderRadius.circular(metrics.radiusSmall),
        border: Border.all(
          color: resolvedBorder,
          width: _focused ? metrics.accentBarWidth : metrics.borderWidth,
        ),
      ),
      // NOTE: no LayoutBuilder — intrinsic-measuring ancestors (Material
      // dialogs, OverflowBar) throw on LayoutBuilder descendants.
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.label,
            style: typo.micro.copyWith(color: resolvedFg),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (widget.onRemove != null) ...[
            SizedBox(width: metrics.sp4),
            Semantics(
              button: true,
              label: 'Remove ${widget.label}',
              child: InkWell(
                onTap: widget.onRemove,
                borderRadius: BorderRadius.circular(metrics.sp4),
                child: Padding(
                  padding: EdgeInsets.all(metrics.sp4 / 2),
                  child: Icon(
                    LucideIcons.x,
                    size: metrics.sp12,
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );

    if (!interactive) return chipBody;

    return Semantics(
      button: true,
      label: widget.label,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowHoverHighlight: (v) => setState(() => _hovered = v),
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap?.call();
              return null;
            },
          ),
        },
        child: GestureDetector(onTap: widget.onTap, child: chipBody),
      ),
    );
  }
}
