import 'package:flutter/material.dart';

import '../../../core/theme/wafa_theme.dart';

/// Floating attach-context menu: workspace + file list with selection state.
class ComposerAttachMenu extends StatelessWidget {
  const ComposerAttachMenu({
    super.key,
    required this.activeWorkspaceName,
    required this.filePaths,
    required this.attached,
    required this.onToggle,
  });

  final String? activeWorkspaceName;
  final List<String> filePaths;
  final List<String> attached;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Material(
      color: Colors.transparent,
      child: Container(
        width: metrics.sp32 * 8 + metrics.sp24,
        constraints: BoxConstraints(maxHeight: metrics.sp32 * 8),
        padding: EdgeInsets.all(metrics.sp8 + metrics.sp4 / 2),
        decoration: BoxDecoration(
          color: colors.bgElevated,
          borderRadius: BorderRadius.circular(metrics.radiusMedium),
          border: Border.all(color: colors.borderStrong),
          boxShadow: metrics.overlayShadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: metrics.sp4),
              child: Text('WORKSPACE & FILES', style: typo.sectionLabel),
            ),
            SizedBox(height: metrics.sp4 + metrics.sp4 / 2),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  if (activeWorkspaceName != null)
                    _AttachItemRow(
                      label: '$activeWorkspaceName/',
                      trailing: 'Workspace',
                      selected: attached.contains(activeWorkspaceName),
                      onTap: () => onToggle(activeWorkspaceName!),
                    ),
                  for (final path in filePaths)
                    _AttachItemRow(
                      label: path,
                      selected: attached.contains(path),
                      isCode: true,
                      onTap: () => onToggle(path),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AttachItemRow extends StatelessWidget {
  const _AttachItemRow({
    required this.label,
    this.trailing,
    required this.selected,
    this.isCode = false,
    required this.onTap,
  });

  final String label;
  final String? trailing;
  final bool selected;
  final bool isCode;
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
          horizontal: metrics.sp8,
          vertical: metrics.sp4 + metrics.sp4 / 2,
        ),
        decoration: BoxDecoration(
          color: selected ? colors.bgSelected : Colors.transparent,
          borderRadius: BorderRadius.circular(metrics.radiusSmall),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: (isCode ? typo.codeSmall : typo.small).copyWith(
                  color: selected ? colors.accentSky : colors.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (trailing != null) Text(trailing!, style: typo.micro),
          ],
        ),
      ),
    );
  }
}
