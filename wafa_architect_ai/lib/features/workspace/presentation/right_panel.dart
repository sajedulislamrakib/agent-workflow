import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:multi_split_view/multi_split_view.dart';

import '../../../core/constants/layout_limits.dart';
import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../shell/domain/shell_models.dart';
import '../domain/workspace_models.dart';
import 'code_inspector.dart';
import 'workspace_tree.dart';

/// Right resizable pane housing Workspace Explorer Tree and Tabbed Code Inspector.
class RightPanel extends StatefulWidget {
  const RightPanel({
    super.key,
    required this.viewMode,
    required this.splitRatio,
    required this.workspaces,
    required this.activeWorkspaceId,
    required this.expandedFolders,
    required this.openTabs,
    required this.activeTabPath,
    required this.wrapLines,
    required this.fontSize,
    required this.isLoading,
    required this.onChangeViewMode,
    required this.onChangeSplitRatio,
    required this.onSelectWorkspace,
    required this.onToggleFolder,
    required this.onOpenFile,
    required this.onSelectTab,
    required this.onCloseTab,
    required this.onToggleWrapLines,
    required this.onChangeFontSize,
    required this.onRefreshWorkspace,
    required this.onScaffoldFirstWorkspace,
    required this.onCopyCode,
    required this.onCopyPath,
    required this.onRevealInFinder,
    required this.onOpenInVsCode,
  });

  final ExplorerViewMode viewMode;
  final double splitRatio;
  final List<WorkspaceProject> workspaces;
  final String activeWorkspaceId;
  final Set<String> expandedFolders;
  final List<OpenFileTab> openTabs;
  final String? activeTabPath;
  final bool wrapLines;
  final double fontSize;
  final bool isLoading;
  final ValueChanged<ExplorerViewMode> onChangeViewMode;
  final ValueChanged<double> onChangeSplitRatio;
  final ValueChanged<String> onSelectWorkspace;
  final ValueChanged<String> onToggleFolder;
  final void Function(String workspaceId, String filePath) onOpenFile;
  final ValueChanged<String> onSelectTab;
  final ValueChanged<String> onCloseTab;
  final VoidCallback onToggleWrapLines;
  final ValueChanged<double> onChangeFontSize;
  final VoidCallback onRefreshWorkspace;
  final VoidCallback onScaffoldFirstWorkspace;
  final void Function(String code, String fileName) onCopyCode;
  final void Function(WorkspaceProject workspace, FileNode node) onCopyPath;
  final void Function(WorkspaceProject workspace, FileNode? node)
      onRevealInFinder;
  final void Function(WorkspaceProject workspace, String filePath)
      onOpenInVsCode;

  @override
  State<RightPanel> createState() => _RightPanelState();
}

class _RightPanelState extends State<RightPanel> {
  late final MultiSplitViewController _verticalController;

  @override
  void initState() {
    super.initState();
    _verticalController = MultiSplitViewController(
      areas: _buildAreas(widget.splitRatio),
    );
  }

  @override
  void didUpdateWidget(covariant RightPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewMode != widget.viewMode) {
      _verticalController.areas = _buildAreas(widget.splitRatio);
    }
  }

  @override
  void dispose() {
    _verticalController.dispose();
    super.dispose();
  }

  List<Area> _buildAreas(double ratio) {
    final clamped = ratio.clamp(LayoutLimits.splitMin, LayoutLimits.splitMax);
    return [
      Area(id: 'tree', flex: clamped),
      Area(id: 'code', flex: 1.0 - clamped),
    ];
  }

  void _persistRatio() {
    if (_verticalController.areas.length < 2) return;
    final treeFlex = _verticalController.areas[0].flex ?? 0.44;
    final codeFlex = _verticalController.areas[1].flex ?? 0.56;
    final total = treeFlex + codeFlex;
    if (total > 0) {
      widget.onChangeSplitRatio(treeFlex / total);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;

    final activeWs = widget.workspaces
            .where((w) => w.id == widget.activeWorkspaceId)
            .firstOrNull ??
        widget.workspaces.firstOrNull;

    return Container(
      decoration: BoxDecoration(
        color: colors.bgSurface,
        border: Border(left: BorderSide(color: colors.borderSubtle)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Mode Toggle & Controls
          Container(
            height: metrics.sp32 + metrics.sp8,
            padding: EdgeInsets.symmetric(horizontal: metrics.sp8 + metrics.sp4 / 2),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: colors.borderSubtle)),
            ),
            child: Row(
              children: [
                _ViewModeToggle(
                  activeMode: widget.viewMode,
                  onSelect: widget.onChangeViewMode,
                ),
                const Spacer(),
                WafaButton(
                  variant: WafaButtonVariant.icon,
                  compact: true,
                  icon: LucideIcons.refreshCw,
                  tooltip: 'Refresh workspace tree',
                  semanticLabel: 'Refresh workspace tree',
                  onPressed: widget.onRefreshWorkspace,
                ),
                SizedBox(width: metrics.sp4 / 2),
                WafaButton(
                  variant: WafaButtonVariant.icon,
                  compact: true,
                  icon: LucideIcons.externalLink,
                  tooltip: 'Open in Finder',
                  semanticLabel: 'Open workspace in Finder',
                  onPressed: activeWs == null
                      ? null
                      : () => widget.onRevealInFinder(activeWs, null),
                ),
              ],
            ),
          ),
          // Body according to viewMode
          Expanded(
            child: switch (widget.viewMode) {
              ExplorerViewMode.tree => _buildTreePane(context, activeWs),
              ExplorerViewMode.code => _buildInspector(),
              ExplorerViewMode.split => MultiSplitViewTheme(
                  data: MultiSplitViewThemeData(
                    dividerThickness: LayoutLimits.dividerThickness,
                    dividerHandleBuffer: LayoutLimits.dividerHandleBuffer,
                    dividerPainter: DividerPainters.background(
                      color: colors.borderSubtle,
                      highlightedColor:
                          colors.accentSky.withValues(alpha: 0.5),
                    ),
                  ),
                  child: MultiSplitView(
                    axis: Axis.vertical,
                    controller: _verticalController,
                    onDividerDragEnd: (_) => _persistRatio(),
                    builder: (context, area) {
                      if (area.id == 'tree') {
                        return _buildTreePane(context, activeWs);
                      }
                      return _buildInspector();
                    },
                  ),
                ),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTreePane(BuildContext context, WorkspaceProject? activeWs) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: metrics.sp8 + metrics.sp4 / 2,
            vertical: metrics.sp8,
          ),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.borderSubtle)),
          ),
          child: widget.workspaces.isNotEmpty && activeWs != null
              ? Container(
                  height: metrics.compactHeight,
                  padding: EdgeInsets.symmetric(horizontal: metrics.sp8),
                  decoration: BoxDecoration(
                    color: colors.bgElevated,
                    borderRadius: BorderRadius.circular(metrics.radiusSmall),
                    border: Border.all(color: colors.borderSubtle),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: activeWs.id,
                      isExpanded: true,
                      dropdownColor: colors.bgElevated,
                      iconEnabledColor: colors.textMuted,
                      style: typo.codeSmall.copyWith(color: colors.textPrimary),
                      onChanged: (value) {
                        if (value != null) widget.onSelectWorkspace(value);
                      },
                      items: [
                        for (final ws in widget.workspaces)
                          DropdownMenuItem<String>(
                            value: ws.id,
                            child: Text(
                              'workspaces/${ws.name}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                  ),
                )
              : Text('WORKSPACES/', style: typo.sectionLabel),
        ),
        Expanded(
          child: widget.isLoading
              ? Padding(
                  padding: EdgeInsets.all(metrics.sp12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WafaSkeletonLine(
                        width: metrics.sp32 * 4,
                        height: metrics.sp12,
                      ),
                      SizedBox(height: metrics.sp8),
                      Padding(
                        padding: EdgeInsets.only(left: metrics.sp12),
                        child: WafaSkeletonLine(
                          width: metrics.sp32 * 5,
                          height: metrics.sp12,
                        ),
                      ),
                      SizedBox(height: metrics.sp8),
                      Padding(
                        padding: EdgeInsets.only(left: metrics.sp24),
                        child: WafaSkeletonLine(
                          width: metrics.sp32 * 4.5,
                          height: metrics.sp12,
                        ),
                      ),
                    ],
                  ),
                )
              : activeWs == null
                  ? WafaEmptyState(
                      compact: true,
                      icon: LucideIcons.folderPlus,
                      title: 'No workspaces yet',
                      description:
                          'Ask Wafa to scaffold a Flutter or backend project under ~/workspaces.',
                      action: WafaButton(
                        variant: WafaButtonVariant.secondary,
                        compact: true,
                        label: 'Scaffold Flutter Workspace',
                        onPressed: widget.onScaffoldFirstWorkspace,
                      ),
                    )
                  : WorkspaceTree(
                      workspace: activeWs,
                      expandedFolders: widget.expandedFolders,
                      activeFilePath: widget.activeTabPath,
                      onToggleFolder: widget.onToggleFolder,
                      onOpenFile: (path) {
                        widget.onOpenFile(activeWs.id, path);
                        if (widget.viewMode == ExplorerViewMode.tree) {
                          widget.onChangeViewMode(ExplorerViewMode.split);
                        }
                      },
                      onCopyPath: (node) => widget.onCopyPath(activeWs, node),
                      onRevealInFinder: (node) =>
                          widget.onRevealInFinder(activeWs, node),
                      onOpenInVsCode: (node) =>
                          widget.onOpenInVsCode(activeWs, node.path),
                    ),
        ),
      ],
    );
  }

  Widget _buildInspector() {
    return CodeInspectorBody(
      workspaces: widget.workspaces,
      openTabs: widget.openTabs,
      activeTabPath: widget.activeTabPath,
      wrapLines: widget.wrapLines,
      fontSize: widget.fontSize,
      onSelectTab: widget.onSelectTab,
      onCloseTab: widget.onCloseTab,
      onToggleWrapLines: widget.onToggleWrapLines,
      onChangeFontSize: widget.onChangeFontSize,
      onCopyCode: widget.onCopyCode,
      onOpenInVsCode: widget.onOpenInVsCode,
    );
  }
}

class _ViewModeToggle extends StatelessWidget {
  const _ViewModeToggle({
    required this.activeMode,
    required this.onSelect,
  });

  final ExplorerViewMode activeMode;
  final ValueChanged<ExplorerViewMode> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Container(
      padding: EdgeInsets.all(metrics.sp4 / 2),
      decoration: BoxDecoration(
        color: colors.bgBase,
        borderRadius: BorderRadius.circular(metrics.radiusSmall),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final mode in ExplorerViewMode.values)
            InkWell(
              onTap: () => onSelect(mode),
              borderRadius: BorderRadius.circular(metrics.sp4),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: metrics.sp8,
                  vertical: metrics.sp4 / 2,
                ),
                decoration: BoxDecoration(
                  color: activeMode == mode
                      ? colors.bgSelected
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(metrics.sp4),
                ),
                child: Text(
                  mode.name[0].toUpperCase() + mode.name.substring(1),
                  style: typo.micro.copyWith(
                    color: activeMode == mode
                        ? colors.textPrimary
                        : colors.textMuted,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
