import 'package:flutter/material.dart';

import '../theme/wafa_theme.dart';
import 'wafa_tooltip.dart';

enum WafaButtonVariant { primary, secondary, ghost, icon }

/// Unified macOS button component supporting primary, secondary, ghost, and icon styles.
class WafaButton extends StatefulWidget {
  const WafaButton({
    super.key,
    this.variant = WafaButtonVariant.primary,
    this.compact = false,
    this.active = false,
    this.onPressed,
    this.tooltip,
    this.shortcut,
    this.semanticLabel,
    this.icon,
    this.label,
    this.child,
    this.foregroundOverride,
    this.borderColorOverride,
  });

  final WafaButtonVariant variant;
  final bool compact;
  final bool active;
  final VoidCallback? onPressed;
  final String? tooltip;
  final String? shortcut;
  final String? semanticLabel;
  final IconData? icon;
  final String? label;
  final Widget? child;
  final Color? foregroundOverride;
  final Color? borderColorOverride;

  @override
  State<WafaButton> createState() => _WafaButtonState();
}

class _WafaButtonState extends State<WafaButton> {
  bool _hovered = false;
  bool _focused = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final enabled = widget.onPressed != null;

    final isIcon = widget.variant == WafaButtonVariant.icon;
    final height = widget.compact
        ? metrics.compactHeight
        : metrics.controlHeight;
    final width = isIcon ? height : null;

    Color bgColor;
    Color fgColor;
    Color borderColor;

    switch (widget.variant) {
      case WafaButtonVariant.primary:
        final isLight = Theme.of(context).brightness == Brightness.light;
        bgColor = _pressed
            ? colors.accentSky.withValues(alpha: 0.85)
            : _hovered
            ? Color.lerp(
                colors.accentSky,
                isLight ? colors.bgBase : colors.textPrimary,
                isLight ? 0.14 : 0.16,
              )!
            : colors.accentSky;
        fgColor = colors.bgBase;
        borderColor = colors.accentSky;
      case WafaButtonVariant.secondary:
        bgColor = _hovered ? colors.bgHover : colors.bgElevated;
        fgColor = widget.foregroundOverride ?? colors.textPrimary;
        borderColor =
            widget.borderColorOverride ??
            (_hovered ? colors.borderStrong : colors.borderStrong);
      case WafaButtonVariant.ghost:
        bgColor = widget.active
            ? colors.bgElevated
            : _hovered
            ? colors.bgHover
            : Colors.transparent;
        fgColor =
            widget.foregroundOverride ??
            (widget.active || _hovered
                ? colors.textPrimary
                : colors.textSecondary);
        borderColor = widget.borderColorOverride ?? Colors.transparent;
      case WafaButtonVariant.icon:
        bgColor = widget.active
            ? colors.bgElevated
            : _hovered
            ? colors.bgHover
            : Colors.transparent;
        fgColor =
            widget.foregroundOverride ??
            (widget.active || _hovered
                ? colors.textPrimary
                : colors.textSecondary);
        borderColor = widget.borderColorOverride ?? Colors.transparent;
    }

    if (_focused) {
      borderColor = colors.accentSky;
    }

    final horizontalPadding = isIcon
        ? 0.0
        : widget.compact
        ? metrics.sp8 + metrics.sp4 / 2
        : metrics.sp12;

    // NOTE: no LayoutBuilder here — Material dialogs/popovers measure
    // children intrinsically (IntrinsicWidth, OverflowBar), and
    // LayoutBuilder throws under intrinsic queries. A plain ellipsis
    // Text is intrinsic-safe in every context.
    Widget content =
        widget.child ??
        Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.icon != null)
              Icon(widget.icon, size: metrics.iconSm, color: fgColor),
            if (widget.icon != null && widget.label != null)
              SizedBox(width: metrics.sp4 + metrics.sp4 / 2),
            if (widget.label != null)
              Text(
                widget.label!,
                style: typo.uiLabel.copyWith(color: fgColor),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        );

    final buttonWidget = Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel ?? widget.label ?? widget.tooltip,
      child: FocusableActionDetector(
        enabled: enabled,
        mouseCursor: enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowHoverHighlight: (v) => setState(() => _hovered = v),
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onPressed?.call();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
          onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
          onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
          onTap: widget.onPressed,
          child: AnimatedOpacity(
            duration: metrics.motionOrZero(context, metrics.motionStandard),
            opacity: enabled ? 1.0 : 0.45,
            child: AnimatedContainer(
              duration: metrics.motionOrZero(context, metrics.motionStandard),
              curve: Curves.easeOut,
              width: width,
              height: height,
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(metrics.radiusSmall),
                border: Border.all(
                  color: borderColor,
                  width: _focused
                      ? metrics.accentBarWidth
                      : metrics.borderWidth,
                ),
              ),
              alignment: Alignment.center,
              child: content,
            ),
          ),
        ),
      ),
    );

    return WafaTooltip(
      message: widget.tooltip,
      shortcut: widget.shortcut,
      child: buttonWidget,
    );
  }
}
