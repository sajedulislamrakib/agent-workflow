import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/utils/code_highlighter.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/workspace_models.dart';

/// Tabbed code inspector with line numbers, syntax highlighting, sticky
/// breadcrumb, and toolbar (Copy Code, Open in VS Code, Wrap, Font Size).
class CodeInspectorBody extends StatelessWidget {
  const CodeInspectorBody({
    super.key,
    required this.workspaces,
    required this.openTabs,
    required this.activeTabPath,
    required this.wrapLines,
    required this.fontSize,
    required this.onSelectTab,
    required this.onCloseTab,
    required this.onToggleWrapLines,
    required this.onChangeFontSize,
    required this.onCopyCode,
    required this.onOpenInVsCode,
  });

  final List<WorkspaceProject> workspaces;
  final List<OpenFileTab> openTabs;
  final String? activeTabPath;
  final bool wrapLines;
  final double fontSize;
  final ValueChanged<String> onSelectTab;
  final ValueChanged<String> onCloseTab;
  final VoidCallback onToggleWrapLines;
  final ValueChanged<double> onChangeFontSize;
  final void Function(String code, String fileName) onCopyCode;
  final void Function(WorkspaceProject workspace, String filePath) onOpenInVsCode;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    final activeTab = openTabs.where((t) => t.path == activeTabPath).firstOrNull ??
        openTabs.firstOrNull;
    final activeWs = activeTab == null
        ? null
        : workspaces.where((w) => w.id == activeTab.workspaceId).firstOrNull;
    final fileNode = (activeWs != null && activeTab != null)
        ? WorkspaceTreeUtils.findFileByPath(activeWs.files, activeTab.path)
        : null;

    if (activeTab == null || activeWs == null || fileNode == null) {
      return ColoredBox(
        color: colors.bgBase.withValues(alpha: 0.4),
        child: const WafaEmptyState(
          compact: true,
          icon: LucideIcons.fileCode2,
          title: 'Select a file to inspect it',
          description:
              'Click any file in the Explorer tree or a file-write badge in the conversation.',
        ),
      );
    }

    final content = fileNode.content ?? '';
    final breadcrumbSegments = [activeWs.name, ...fileNode.path.split('/')];

    return ColoredBox(
      color: colors.bgBase.withValues(alpha: 0.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Closable File Tabs
          Container(
            height: metrics.controlHeight,
            decoration: BoxDecoration(
              color: colors.bgSurface,
              border: Border(bottom: BorderSide(color: colors.borderSubtle)),
            ),
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final tab in openTabs)
                  _InspectorFileTab(
                    tab: tab,
                    active: tab.path == activeTab.path,
                    onSelect: () => onSelectTab(tab.path),
                    onClose: () => onCloseTab(tab.path),
                  ),
              ],
            ),
          ),
          // Inspector Toolbar
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: metrics.sp8,
              vertical: metrics.sp4 + metrics.sp4 / 2,
            ),
            decoration: BoxDecoration(
              color: colors.bgSurface.withValues(alpha: 0.9),
              border: Border(bottom: BorderSide(color: colors.borderSubtle)),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minWidth: constraints.maxWidth),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          WafaButton(
                            variant: WafaButtonVariant.ghost,
                            compact: true,
                            icon: LucideIcons.copy,
                            label: 'Copy Code',
                            tooltip: 'Copy Code',
                            shortcut: 'Cmd+Shift+C',
                            onPressed: () => onCopyCode(content, fileNode.name),
                          ),
                          SizedBox(width: metrics.sp4),
                          WafaButton(
                            variant: WafaButtonVariant.ghost,
                            compact: true,
                            icon: LucideIcons.externalLink,
                            label: 'VS Code',
                            tooltip: 'Open in VS Code',
                            onPressed: () =>
                                onOpenInVsCode(activeWs, fileNode.path),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(width: metrics.sp8),
                          WafaButton(
                            variant: WafaButtonVariant.icon,
                            compact: true,
                            active: wrapLines,
                            icon: LucideIcons.wrapText,
                            tooltip:
                                wrapLines ? 'Disable line wrap' : 'Wrap lines',
                            semanticLabel: 'Toggle wrap lines',
                            foregroundOverride:
                                wrapLines ? colors.accentSky : null,
                            onPressed: onToggleWrapLines,
                          ),
                          SizedBox(width: metrics.sp4 + metrics.sp4 / 2),
                          Container(
                            decoration: BoxDecoration(
                              color: colors.bgElevated,
                              borderRadius: BorderRadius.circular(
                                metrics.radiusSmall,
                              ),
                              border: Border.all(color: colors.borderSubtle),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _FontStepButton(
                                  icon: LucideIcons.minus,
                                  semanticLabel: 'Decrease code font size',
                                  onTap: () => onChangeFontSize(-1),
                                ),
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: metrics.sp4 + metrics.sp4 / 2,
                                  ),
                                  child: Text(
                                    '${fontSize.round()}',
                                    style: typo.micro.copyWith(
                                      color: colors.textSecondary,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                                _FontStepButton(
                                  icon: LucideIcons.plus,
                                  semanticLabel: 'Increase code font size',
                                  onTap: () => onChangeFontSize(1),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Sticky Breadcrumb
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: metrics.sp12,
              vertical: metrics.sp4 + metrics.sp4 / 2,
            ),
            decoration: BoxDecoration(
              color: colors.bgBase.withValues(alpha: 0.95),
              border: Border(bottom: BorderSide(color: colors.borderSubtle)),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < breadcrumbSegments.length; i++) ...[
                    if (i > 0)
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: metrics.sp4),
                        child: Icon(
                          LucideIcons.chevronRight,
                          size: metrics.sp12,
                          color: colors.textMuted,
                        ),
                      ),
                    Text(
                      breadcrumbSegments[i],
                      style: (i == breadcrumbSegments.length - 1
                              ? typo.codeSmall.copyWith(color: colors.textPrimary)
                              : typo.micro),
                    ),
                  ],
                ],
              ),
            ),
          ),
          // Code Viewport
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: metrics.sp8,
                vertical: metrics.sp12,
              ),
              child: HighlightedCodeLines(
                code: content,
                language: fileNode.language ?? 'dart',
                showLineNumbers: true,
                wrapLines: wrapLines,
                fontSize: fontSize,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InspectorFileTab extends StatefulWidget {
  const _InspectorFileTab({
    required this.tab,
    required this.active,
    required this.onSelect,
    required this.onClose,
  });

  final OpenFileTab tab;
  final bool active;
  final VoidCallback onSelect;
  final VoidCallback onClose;

  @override
  State<_InspectorFileTab> createState() => _InspectorFileTabState();
}

class _InspectorFileTabState extends State<_InspectorFileTab> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    final bg = widget.active
        ? colors.bgSelected
        : _hovered
            ? colors.bgHover
            : colors.bgSurface;

    return Listener(
      onPointerDown: (event) {
        if (event.buttons == kMiddleMouseButton) {
          widget.onClose();
        }
      },
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onSelect,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: metrics.sp8 + metrics.sp4 / 2),
            decoration: BoxDecoration(
              color: bg,
              border: Border(right: BorderSide(color: colors.borderSubtle)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.tab.modified) ...[
                  Container(
                    width: metrics.dotSize,
                    height: metrics.dotSize,
                    decoration: BoxDecoration(
                      color: colors.accentAmber,
                      shape: BoxShape.circle,
                    ),
                  ),
                  SizedBox(width: metrics.sp4 + metrics.sp4 / 2),
                ],
                Text(
                  widget.tab.name,
                  style: typo.codeSmall.copyWith(
                    color: widget.active
                        ? colors.textPrimary
                        : colors.textSecondary,
                  ),
                ),
                SizedBox(width: metrics.sp4 + metrics.sp4 / 2),
                Semantics(
                  button: true,
                  label: 'Close ${widget.tab.name}',
                  child: InkWell(
                    onTap: widget.onClose,
                    borderRadius: BorderRadius.circular(metrics.radiusSmall),
                    child: Padding(
                      padding: EdgeInsets.all(metrics.sp4 / 2),
                      child: Icon(
                        LucideIcons.x,
                        size: metrics.sp12,
                        color: colors.textMuted,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FontStepButton extends StatelessWidget {
  const _FontStepButton({
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;

    return Semantics(
      button: true,
      label: semanticLabel,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: metrics.sp24,
          height: metrics.sp24,
          child: Icon(icon, size: metrics.sp12, color: colors.textSecondary),
        ),
      ),
    );
  }
}
