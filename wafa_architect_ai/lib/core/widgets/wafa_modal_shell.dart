import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/wafa_theme.dart';
import 'wafa_button.dart';

/// Shared Wafa-styled modal shell: header (icon + title + close), scrollable
/// body, and an optional right-aligned action bar.
class WafaModalShell extends StatelessWidget {
  const WafaModalShell({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.child,
    this.actions = const [],
    this.width = 460,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget child;
  final List<Widget> actions;
  final double width;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: EdgeInsets.all(metrics.sp24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: width,
          maxHeight: MediaQuery.sizeOf(context).height * 0.82,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: colors.bgElevated,
            borderRadius: BorderRadius.circular(metrics.radiusLarge),
            border: Border.all(color: colors.borderStrong),
            boxShadow: metrics.overlayShadow,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: metrics.sp16,
                  vertical: metrics.sp12,
                ),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: colors.borderSubtle),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(icon, size: metrics.iconMd, color: colors.accentSky),
                    SizedBox(width: metrics.sp8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: typo.body.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (subtitle != null) ...[
                            SizedBox(height: metrics.sp4 / 2),
                            Text(subtitle!, style: typo.micro),
                          ],
                        ],
                      ),
                    ),
                    WafaButton(
                      variant: WafaButtonVariant.icon,
                      compact: true,
                      icon: LucideIcons.x,
                      semanticLabel: 'Close dialog',
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(metrics.sp16),
                  child: child,
                ),
              ),
              if (actions.isNotEmpty)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: metrics.sp16,
                    vertical: metrics.sp12,
                  ),
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: colors.borderSubtle)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      for (var i = 0; i < actions.length; i++) ...[
                        if (i > 0) SizedBox(width: metrics.sp8),
                        actions[i],
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A labelled Wafa-styled text field supporting single and multi-line input.
class WafaLabeledField extends StatelessWidget {
  const WafaLabeledField({
    super.key,
    required this.label,
    required this.controller,
    this.hintText,
    this.autofocus = false,
    this.enabled = true,
    this.maxLines = 1,
    this.obscureText = false,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final String? hintText;
  final bool autofocus;
  final bool enabled;
  final int maxLines;
  final bool obscureText;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final multiline = maxLines > 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: typo.sectionLabel),
        SizedBox(height: metrics.sp8),
        Container(
          height: multiline ? null : metrics.controlHeight,
          constraints: multiline
              ? BoxConstraints(minHeight: metrics.controlHeight)
              : null,
          padding: EdgeInsets.symmetric(
            horizontal: metrics.sp12,
            vertical: multiline ? metrics.sp8 : 0,
          ),
          decoration: BoxDecoration(
            color: colors.bgSurface,
            borderRadius: BorderRadius.circular(metrics.radiusSmall),
            border: Border.all(color: colors.borderStrong),
          ),
          alignment: multiline ? null : Alignment.centerLeft,
          child: TextField(
            controller: controller,
            enabled: enabled,
            autofocus: autofocus,
            maxLines: maxLines,
            obscureText: obscureText,
            minLines: multiline ? maxLines : 1,
            onSubmitted: onSubmitted,
            style: typo.codeSmall.copyWith(color: colors.textPrimary),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              hintText: hintText,
              hintStyle: typo.codeSmall.copyWith(color: colors.textMuted),
            ),
          ),
        ),
      ],
    );
  }
}
