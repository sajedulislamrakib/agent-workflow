import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../application/state_preset_controller.dart';

/// Popover for switching across all 11 preview states.
class StateSwitcherPopover extends StatelessWidget {
  const StateSwitcherPopover({
    super.key,
    required this.open,
    required this.activePreset,
    required this.onSelectPreset,
    required this.onClose,
  });

  final bool open;
  final AppStatePreset activePreset;
  final ValueChanged<AppStatePreset> onSelectPreset;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    if (!open) return const SizedBox.shrink();

    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Positioned.fill(
      child: GestureDetector(
        onTap: onClose,
        child: ColoredBox(
          color: Colors.transparent,
          child: Align(
            alignment: Alignment.bottomLeft,
            child: Padding(
              padding: EdgeInsets.only(
                left: metrics.sp12,
                bottom: metrics.sp32 + metrics.sp20,
              ),
              child: GestureDetector(
                onTap: () {},
                child: Container(
                  width: metrics.sp32 * 10 + metrics.sp20,
                  decoration: BoxDecoration(
                    color: colors.bgElevated,
                    borderRadius: BorderRadius.circular(metrics.radiusMedium),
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
                          horizontal: metrics.sp12 + metrics.sp4 / 2,
                          vertical: metrics.sp8 + metrics.sp4 / 2,
                        ),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: colors.borderSubtle),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              LucideIcons.slidersHorizontal,
                              size: metrics.iconSm,
                              color: colors.accentSky,
                            ),
                            SizedBox(width: metrics.sp8),
                            Expanded(
                              child: Text(
                                'State Preview Switcher (11 States)',
                                style: typo.uiLabel,
                              ),
                            ),
                            WafaButton(
                              variant: WafaButtonVariant.icon,
                              compact: true,
                              icon: LucideIcons.x,
                              semanticLabel: 'Close state switcher',
                              onPressed: onClose,
                            ),
                          ],
                        ),
                      ),
                      ConstrainedBox(
                        constraints:
                            BoxConstraints(maxHeight: metrics.sp32 * 13),
                        child: SingleChildScrollView(
                          padding: EdgeInsets.all(metrics.sp4 + metrics.sp4 / 2),
                          child: Column(
                            children: [
                              for (final preset in AppStatePreset.values)
                                _PresetRow(
                                  preset: preset,
                                  selected: preset == activePreset,
                                  onTap: () {
                                    onSelectPreset(preset);
                                    onClose();
                                  },
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PresetRow extends StatelessWidget {
  const _PresetRow({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final AppStatePreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(metrics.radiusSmall),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: metrics.sp8 + metrics.sp4 / 2,
          vertical: metrics.sp8,
        ),
        decoration: BoxDecoration(
          color: selected ? colors.bgSelected : Colors.transparent,
          borderRadius: BorderRadius.circular(metrics.radiusSmall),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    preset.label,
                    style: typo.uiLabel.copyWith(color: colors.textPrimary),
                  ),
                  SizedBox(height: metrics.sp4 / 2),
                  Text(
                    preset.description,
                    style: typo.micro,
                  ),
                ],
              ),
            ),
            if (selected)
              Icon(
                LucideIcons.check,
                size: metrics.iconSm,
                color: colors.accentSky,
              ),
          ],
        ),
      ),
    );
  }
}
