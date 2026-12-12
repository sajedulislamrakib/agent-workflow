import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';

/// Segmented Light / Dark / System selector for the settings workspace.
class SettingsAppearanceSection extends StatelessWidget {
  const SettingsAppearanceSection({
    super.key,
    required this.themeMode,
    required this.onChanged,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    const options = [
      (ThemeMode.dark, 'Dark', LucideIcons.moon),
      (ThemeMode.light, 'Light', LucideIcons.sun),
      (ThemeMode.system, 'System', LucideIcons.monitor),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Appearance', style: typo.sectionLabel),
        SizedBox(height: metrics.sp8),
        Row(
          children: [
            for (var i = 0; i < options.length; i++) ...[
              if (i > 0) SizedBox(width: metrics.sp8),
              Expanded(
                child: _AppearanceOption(
                  label: options[i].$2,
                  icon: options[i].$3,
                  selected: themeMode == options[i].$1,
                  onTap: () => onChanged(options[i].$1),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _AppearanceOption extends StatefulWidget {
  const _AppearanceOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_AppearanceOption> createState() => _AppearanceOptionState();
}

class _AppearanceOptionState extends State<_AppearanceOption> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    final bgColor = widget.selected
        ? colors.bgSelected
        : _hovered
        ? colors.bgHover
        : colors.bgSurface;
    final borderColor = _focused || widget.selected
        ? colors.accentSky
        : colors.borderSubtle;
    final fgColor = widget.selected ? colors.textPrimary : colors.textSecondary;

    return Semantics(
      button: true,
      selected: widget.selected,
      label: '${widget.label} theme',
      excludeSemantics: true,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap();
              return null;
            },
          ),
        },
        child: MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            onTap: widget.onTap,
            child: AnimatedContainer(
              duration: disableMotion ? Duration.zero : metrics.motionStandard,
              curve: Curves.easeOut,
              height: metrics.controlHeight,
              padding: EdgeInsets.symmetric(horizontal: metrics.sp12),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(metrics.radiusSmall),
                border: Border.all(
                  color: borderColor,
                  width: _focused ? 1.5 : 1,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    widget.icon,
                    size: metrics.iconSm,
                    color: widget.selected ? colors.accentSky : fgColor,
                  ),
                  SizedBox(width: metrics.sp8),
                  Flexible(
                    child: Text(
                      widget.label,
                      style: typo.small.copyWith(
                        color: fgColor,
                        fontWeight: widget.selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
