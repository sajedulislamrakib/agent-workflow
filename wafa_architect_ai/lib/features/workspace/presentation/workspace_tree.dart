import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../domain/workspace_models.dart';

/// Hierarchical file tree with expand/collapse chevrons, amber AI-changed dot,
/// and macOS right-click context menu (Copy path, Reveal in Finder, Open in VS Code).
class WorkspaceTree extends StatelessWidget {
  const WorkspaceTree({
    super.key,
    required this.workspace,
    required this.expandedFolders,
    required this.activeFilePath,
    required this.onToggleFolder,
    required this.onOpenFile,
    required this.onCopyPath,
    required this.onRevealInFinder,
    required this.onOpenInVsCode,
  });

  final WorkspaceProject workspace;
  final Set<String> expandedFolders;
  final String? activeFilePath;
  final ValueChanged<String> onToggleFolder;
  final ValueChanged<String> onOpenFile;
  final ValueChanged<FileNode> onCopyPath;
  final ValueChanged<FileNode> onRevealInFinder;
  final ValueChanged<FileNode> onOpenInVsCode;

  @override
  Widget build(BuildContext context) {
    final metrics = context.wafaMetrics;
    final rows = <Widget>[];

    void walk(List<FileNode> nodes, int depth) {
      for (final node in nodes) {
        final isExpanded = node.isFolder && expandedFolders.contains(node.path);
        final isSelected = !node.isFolder && node.path == activeFilePath;

        rows.add(
          _WorkspaceTreeRow(
            key: ValueKey('tree-${workspace.id}-${node.path}'),
            node: node,
            depth: depth,
            isExpanded: isExpanded,
            isSelected: isSelected,
            onTap: () {
              if (node.isFolder) {
                onToggleFolder(node.path);
              } else {
                onOpenFile(node.path);
              }
            },
            onSecondaryTap: (globalPosition) => _showContextMenu(
              context,
              globalPosition,
              node,
            ),
          ),
        );

        if (node.isFolder && isExpanded && node.children.isNotEmpty) {
          walk(node.children, depth + 1);
        }
      }
    }

    walk(workspace.files, 0);

    return ListView(
      padding: EdgeInsets.symmetric(
        horizontal: metrics.sp4 + metrics.sp4 / 2,
        vertical: metrics.sp8,
      ),
      children: rows,
    );
  }

  Future<void> _showContextMenu(
    BuildContext context,
    Offset globalPosition,
    FileNode node,
  ) async {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    final size = overlay?.size ?? const Size(1440, 900);

    final selection = await showMenu<_TreeMenuAction>(
      context: context,
      color: colors.bgElevated,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(metrics.radiusMedium),
        side: BorderSide(color: colors.borderStrong),
      ),
      position: RelativeRect.fromLTRB(
        globalPosition.dx,
        globalPosition.dy,
        size.width - globalPosition.dx,
        size.height - globalPosition.dy,
      ),
      items: [
        _buildMenuItem(
          value: _TreeMenuAction.copyPath,
          icon: LucideIcons.copy,
          label: 'Copy path',
          colors: colors,
          metrics: metrics,
          typo: typo,
        ),
        _buildMenuItem(
          value: _TreeMenuAction.revealInFinder,
          icon: LucideIcons.externalLink,
          label: 'Reveal in Finder',
          colors: colors,
          metrics: metrics,
          typo: typo,
        ),
        _buildMenuItem(
          value: _TreeMenuAction.openInVsCode,
          icon: LucideIcons.code2,
          label: 'Open in VS Code',
          colors: colors,
          metrics: metrics,
          typo: typo,
        ),
      ],
    );

    switch (selection) {
      case _TreeMenuAction.copyPath:
        onCopyPath(node);
      case _TreeMenuAction.revealInFinder:
        onRevealInFinder(node);
      case _TreeMenuAction.openInVsCode:
        onOpenInVsCode(node);
      case null:
        break;
    }
  }

  PopupMenuItem<_TreeMenuAction> _buildMenuItem({
    required _TreeMenuAction value,
    required IconData icon,
    required String label,
    required WafaColors colors,
    required WafaMetrics metrics,
    required WafaTypography typo,
  }) {
    return PopupMenuItem<_TreeMenuAction>(
      value: value,
      height: metrics.controlHeight,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: metrics.iconSm, color: colors.textSecondary),
          SizedBox(width: metrics.sp8),
          Text(label, style: typo.small.copyWith(color: colors.textPrimary)),
        ],
      ),
    );
  }
}

enum _TreeMenuAction { copyPath, revealInFinder, openInVsCode }

class _WorkspaceTreeRow extends StatefulWidget {
  const _WorkspaceTreeRow({
    super.key,
    required this.node,
    required this.depth,
    required this.isExpanded,
    required this.isSelected,
    required this.onTap,
    required this.onSecondaryTap,
  });

  final FileNode node;
  final int depth;
  final bool isExpanded;
  final bool isSelected;
  final VoidCallback onTap;
  final ValueChanged<Offset> onSecondaryTap;

  @override
  State<_WorkspaceTreeRow> createState() => _WorkspaceTreeRowState();
}

class _WorkspaceTreeRowState extends State<_WorkspaceTreeRow> {
  bool _hovered = false;

  IconData _fileIcon(FileNode node, bool expanded) {
    if (node.isFolder) {
      return expanded ? LucideIcons.folderOpen : LucideIcons.folder;
    }
    if (node.name.endsWith('.yaml') || node.name.endsWith('.json')) {
      return LucideIcons.fileJson;
    }
    if (node.name.endsWith('.md')) {
      return LucideIcons.fileText;
    }
    return LucideIcons.fileCode2;
  }

  Color _fileIconColor(WafaColors colors, FileNode node, bool expanded) {
    if (node.isFolder) {
      return expanded
          ? colors.accentSky.withValues(alpha: 0.85)
          : colors.textSecondary;
    }
    if (node.name.endsWith('.yaml') || node.name.endsWith('.json')) {
      return colors.accentAmber;
    }
    if (node.name.endsWith('.md')) {
      return colors.textSecondary;
    }
    return colors.accentSky;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final node = widget.node;
    final changed = node.statusFlag != FileStatusFlag.none;

    final bg = widget.isSelected
        ? colors.bgSelected
        : _hovered
            ? colors.bgHover
            : Colors.transparent;

    final textColor = widget.isSelected
        ? colors.textPrimary
        : node.statusFlag == FileStatusFlag.modified
            ? colors.accentAmber
            : changed || _hovered
                ? colors.textPrimary
                : colors.textSecondary;

    final leftIndent =
        metrics.sp8 + metrics.sp4 / 2 + widget.depth * (metrics.sp12 + metrics.sp4 / 2);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onSecondaryTapUp: (details) =>
            widget.onSecondaryTap(details.globalPosition),
        child: AnimatedContainer(
          duration: metrics.motionOrZero(context, metrics.motionFast),
          height: metrics.compactHeight,
          padding: EdgeInsets.only(left: leftIndent, right: metrics.sp8),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(metrics.radiusSmall),
          ),
          child: Row(
            children: [
              if (node.isFolder)
                Icon(
                  widget.isExpanded
                      ? LucideIcons.chevronDown
                      : LucideIcons.chevronRight,
                  size: metrics.sp12,
                  color: colors.textMuted,
                )
              else
                SizedBox(width: metrics.sp12),
              SizedBox(width: metrics.sp4 + metrics.sp4 / 2),
              Icon(
                _fileIcon(node, widget.isExpanded),
                size: metrics.iconSm,
                color: _fileIconColor(colors, node, widget.isExpanded),
              ),
              SizedBox(width: metrics.sp4 + metrics.sp4 / 2),
              Expanded(
                child: Text(
                  node.name,
                  style: typo.small.copyWith(color: textColor),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (changed)
                Tooltip(
                  message: node.statusFlag == FileStatusFlag.added
                      ? 'Created by Wafa AI'
                      : 'Modified by Wafa AI',
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (node.statusFlag == FileStatusFlag.added) ...[
                        Text(
                          'new',
                          style: typo.micro.copyWith(color: colors.accentAmber),
                        ),
                        SizedBox(width: metrics.sp4),
                      ],
                      Container(
                        width: metrics.dotSize,
                        height: metrics.dotSize,
                        decoration: BoxDecoration(
                          color: colors.accentAmber,
                          shape: BoxShape.circle,
                        ),
                      ),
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
