import 'package:flutter/material.dart';

import '../../../core/theme/wafa_theme.dart';
import 'command_palette_dialog.dart';

/// A single selectable command-palette result row.
class PaletteResultRow extends StatelessWidget {
  const PaletteResultRow({
    super.key,
    required this.item,
    required this.index,
    required this.selected,
    required this.icon,
    required this.iconColor,
    required this.onHover,
    required this.onTap,
  });

  final CommandPaletteResult item;
  final int index;
  final bool selected;
  final IconData icon;
  final Color iconColor;
  final ValueChanged<int> onHover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => onHover(index),
      child: GestureDetector(
        onTap: onTap,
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
            children: [
              Icon(icon, size: metrics.iconSm, color: iconColor),
              SizedBox(width: metrics.sp8 + metrics.sp4 / 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: typo.bodyMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (item.subtitle != null)
                      Text(
                        item.subtitle!,
                        style: typo.micro,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              if (item.shortcut != null) ...[
                SizedBox(width: metrics.sp8),
                KbdTag(label: item.shortcut!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A small keyboard-shortcut tag (e.g. `Cmd+K`).
class KbdTag extends StatelessWidget {
  const KbdTag({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: metrics.sp4 + metrics.sp4 / 2,
        vertical: metrics.sp4 / 2,
      ),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(metrics.sp4),
        border: Border.all(color: colors.borderStrong),
      ),
      child: Text(
        label,
        style: typo.codeSmall.copyWith(
          fontSize: typo.micro.fontSize,
          color: colors.textSecondary,
        ),
      ),
    );
  }
}
