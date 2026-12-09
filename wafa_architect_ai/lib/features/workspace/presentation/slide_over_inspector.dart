import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/layout_limits.dart';
import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/workspace_models.dart';
import 'code_inspector.dart';

/// 560px slide-over inspector drawer used when the right explorer panel is collapsed.
class SlideOverInspectorDrawer extends StatelessWidget {
  const SlideOverInspectorDrawer({
    super.key,
    required this.open,
    required this.workspaces,
    required this.openTabs,
    required this.activeTabPath,
    required this.wrapLines,
    required this.fontSize,
    required this.onClose,
    required this.onSelectTab,
    required this.onCloseTab,
    required this.onToggleWrapLines,
    required this.onChangeFontSize,
    required this.onCopyCode,
    required this.onOpenInVsCode,
  });

  final bool open;
  final List<WorkspaceProject> workspaces;
  final List<OpenFileTab> openTabs;
  final String? activeTabPath;
  final bool wrapLines;
  final double fontSize;
  final VoidCallback onClose;
  final ValueChanged<String> onSelectTab;
  final ValueChanged<String> onCloseTab;
  final VoidCallback onToggleWrapLines;
  final ValueChanged<double> onChangeFontSize;
  final void Function(String code, String fileName) onCopyCode;
  final void Function(WorkspaceProject workspace, String filePath) onOpenInVsCode;

  @override
  Widget build(BuildContext context) {
    if (!open) return const SizedBox.shrink();

    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Positioned(
      top: metrics.titleBarHeight,
      left: 0,
      right: 0,
      bottom: 0,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: onClose,
              child: ColoredBox(color: colors.bgBase.withValues(alpha: 0.45)),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              width: LayoutLimits.slideOverInspectorWidth,
              decoration: BoxDecoration(
                color: colors.bgSurface,
                border: Border(left: BorderSide(color: colors.borderStrong)),
                boxShadow: metrics.overlayShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    height: metrics.sp32 + metrics.sp8,
                    padding: EdgeInsets.symmetric(horizontal: metrics.sp12),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: colors.borderSubtle),
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(
                          'QUICK INSPECTOR DRAWER · 560PX',
                          style: typo.sectionLabel.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                        const Spacer(),
                        WafaButton(
                          variant: WafaButtonVariant.icon,
                          compact: true,
                          icon: LucideIcons.x,
                          tooltip: 'Close drawer',
                          shortcut: 'Esc',
                          semanticLabel: 'Close slide-over inspector',
                          onPressed: onClose,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: CodeInspectorBody(
                      workspaces: workspaces,
                      openTabs: openTabs,
                      activeTabPath: activeTabPath,
                      wrapLines: wrapLines,
                      fontSize: fontSize,
                      onSelectTab: onSelectTab,
                      onCloseTab: onCloseTab,
                      onToggleWrapLines: onToggleWrapLines,
                      onChangeFontSize: onChangeFontSize,
                      onCopyCode: onCopyCode,
                      onOpenInVsCode: onOpenInVsCode,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
