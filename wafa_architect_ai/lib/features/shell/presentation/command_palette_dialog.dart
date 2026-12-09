import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/layout_limits.dart';
import '../../../core/theme/wafa_theme.dart';
import '../../sessions/domain/session_models.dart';
import '../../workspace/domain/workspace_models.dart';
import '../application/state_preset_controller.dart';

enum PaletteCategory {
  actions('Actions'),
  sessions('Sessions'),
  workspaces('Workspaces'),
  files('Files');

  const PaletteCategory(this.label);
  final String label;
}

@immutable
class CommandPaletteResult {
  const CommandPaletteResult({
    required this.category,
    required this.id,
    required this.title,
    this.subtitle,
    this.shortcut,
    this.sessionId,
    this.workspaceId,
    this.filePath,
    this.actionId,
  });

  final PaletteCategory category;
  final String id;
  final String title;
  final String? subtitle;
  final String? shortcut;
  final String? sessionId;
  final String? workspaceId;
  final String? filePath;
  final String? actionId;
}

/// 560px Cmd+K modal grouping Actions, Sessions, Workspaces, and Files
/// with keyboard traversal (Up/Down/Enter/Esc).
class CommandPaletteDialog extends StatefulWidget {
  const CommandPaletteDialog({
    super.key,
    required this.open,
    required this.sessions,
    required this.workspaces,
    required this.actions,
    required this.onClose,
    required this.onExecute,
  });

  final bool open;
  final List<SessionItem> sessions;
  final List<WorkspaceProject> workspaces;
  final List<PaletteActionItem> actions;
  final VoidCallback onClose;
  final ValueChanged<CommandPaletteResult> onExecute;

  @override
  State<CommandPaletteDialog> createState() => _CommandPaletteDialogState();
}

class _CommandPaletteDialogState extends State<CommandPaletteDialog> {
  final TextEditingController _queryController = TextEditingController();
  late final FocusNode _inputFocusNode;
  int _activeIndex = 0;

  @override
  void initState() {
    super.initState();
    _inputFocusNode = FocusNode(onKeyEvent: _handleKeyEvent);
  }

  @override
  void didUpdateWidget(covariant CommandPaletteDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.open && widget.open) {
      _queryController.clear();
      _activeIndex = 0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _inputFocusNode.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _queryController.dispose();
    _inputFocusNode.dispose();
    super.dispose();
  }

  Map<PaletteCategory, List<CommandPaletteResult>> _search() {
    final q = _queryController.text.trim().toLowerCase();
    bool matches(String text) => q.isEmpty || text.toLowerCase().contains(q);

    final actionResults = widget.actions
        .where((a) =>
            matches(a.label) ||
            (a.description != null && matches(a.description!)))
        .map(
          (a) => CommandPaletteResult(
            category: PaletteCategory.actions,
            id: 'action:${a.id}',
            title: a.label,
            subtitle: a.description,
            shortcut: a.shortcut,
            actionId: a.id,
          ),
        )
        .toList(growable: false);

    final sessionResults = widget.sessions
        .where((s) => matches(s.title) || matches(s.stack))
        .take(6)
        .map(
          (s) => CommandPaletteResult(
            category: PaletteCategory.sessions,
            id: 'session:${s.id}',
            title: s.title,
            subtitle: '${s.stack} · ${s.displayTime}',
            sessionId: s.id,
          ),
        )
        .toList(growable: false);

    final workspaceResults = widget.workspaces
        .where((w) =>
            matches(w.name) ||
            matches(w.description) ||
            w.stack.any(matches))
        .take(5)
        .map(
          (w) => CommandPaletteResult(
            category: PaletteCategory.workspaces,
            id: 'workspace:${w.id}',
            title: w.name,
            subtitle: w.rootPath,
            workspaceId: w.id,
          ),
        )
        .toList(growable: false);

    final fileResults = <CommandPaletteResult>[];
    for (final ws in widget.workspaces) {
      for (final f in WorkspaceTreeUtils.flattenFiles(ws.files)) {
        if (matches(f.name) || matches(f.path)) {
          fileResults.add(
            CommandPaletteResult(
              category: PaletteCategory.files,
              id: 'file:${ws.id}:${f.path}',
              title: f.name,
              subtitle: '${ws.name}/${f.path}',
              workspaceId: ws.id,
              filePath: f.path,
            ),
          );
        }
        if (fileResults.length >= 8) break;
      }
      if (fileResults.length >= 8) break;
    }

    return {
      PaletteCategory.actions: actionResults,
      PaletteCategory.sessions: sessionResults,
      PaletteCategory.workspaces: workspaceResults,
      PaletteCategory.files: fileResults,
    };
  }

  List<CommandPaletteResult> _flatten(
    Map<PaletteCategory, List<CommandPaletteResult>> grouped,
  ) {
    return [
      for (final cat in PaletteCategory.values) ...grouped[cat] ?? const [],
    ];
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    if (event.logicalKey == LogicalKeyboardKey.escape) {
      widget.onClose();
      return KeyEventResult.handled;
    }

    final flat = _flatten(_search());
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      setState(() {
        _activeIndex = flat.isEmpty ? 0 : (_activeIndex + 1) % flat.length;
      });
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      setState(() {
        _activeIndex = flat.isEmpty
            ? 0
            : (_activeIndex - 1 + flat.length) % flat.length;
      });
      return KeyEventResult.handled;
    }
    if ((event.logicalKey == LogicalKeyboardKey.enter ||
            event.logicalKey == LogicalKeyboardKey.numpadEnter) &&
        flat.isNotEmpty &&
        _activeIndex < flat.length) {
      widget.onExecute(flat[_activeIndex]);
      widget.onClose();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  IconData _categoryIcon(PaletteCategory category) {
    return switch (category) {
      PaletteCategory.sessions => LucideIcons.messageSquare,
      PaletteCategory.workspaces => LucideIcons.folder,
      PaletteCategory.files => LucideIcons.fileCode2,
      PaletteCategory.actions => LucideIcons.zap,
    };
  }

  Color _categoryColor(WafaColors colors, PaletteCategory category) {
    return switch (category) {
      PaletteCategory.sessions => colors.accentSky,
      PaletteCategory.workspaces => colors.accentAmber,
      PaletteCategory.files => colors.statusSuccess,
      PaletteCategory.actions => colors.accentSky,
    };
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.open) return const SizedBox.shrink();

    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    final grouped = _search();
    final flat = _flatten(grouped);
    if (_activeIndex >= flat.length) _activeIndex = 0;

    var runningIndex = 0;

    return Positioned.fill(
      child: GestureDetector(
        onTap: widget.onClose,
        child: ColoredBox(
          color: colors.bgBase.withValues(alpha: 0.72),
          child: Align(
            alignment: const Alignment(0, -0.45),
            child: GestureDetector(
              onTap: () {},
              child: Container(
                width: LayoutLimits.commandPaletteWidth,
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
                    // Search bar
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
                          Icon(
                            LucideIcons.search,
                            size: metrics.iconMd,
                            color: colors.textMuted,
                          ),
                          SizedBox(width: metrics.sp12),
                          Expanded(
                            child: TextField(
                              key: const Key('command-palette-input'),
                              controller: _queryController,
                              focusNode: _inputFocusNode,
                              onChanged: (_) =>
                                  setState(() => _activeIndex = 0),
                              style: typo.body,
                              decoration: InputDecoration(
                                isDense: true,
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.zero,
                                hintText:
                                    'Search sessions, workspaces, files, or actions...',
                                hintStyle: typo.body.copyWith(
                                  color: colors.textMuted,
                                ),
                              ),
                            ),
                          ),
                          _KbdTag(label: 'Esc'),
                        ],
                      ),
                    ),
                    // Results
                    ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: metrics.sp32 * 12),
                      child: flat.isEmpty
                          ? Padding(
                              padding: EdgeInsets.symmetric(
                                vertical: metrics.sp32,
                                horizontal: metrics.sp16,
                              ),
                              child: Text(
                                'No matching sessions, files, or actions for "${_queryController.text}".',
                                textAlign: TextAlign.center,
                                style: typo.small.copyWith(
                                  color: colors.textMuted,
                                ),
                              ),
                            )
                          : SingleChildScrollView(
                              padding: EdgeInsets.all(metrics.sp8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  for (final category in PaletteCategory.values)
                                    if ((grouped[category] ?? const [])
                                        .isNotEmpty) ...[
                                      Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: metrics.sp8,
                                          vertical: metrics.sp4 + metrics.sp4 / 2,
                                        ),
                                        child: Text(
                                          category.label.toUpperCase(),
                                          style: typo.sectionLabel,
                                        ),
                                      ),
                                      for (final item in grouped[category]!)
                                        _PaletteRow(
                                          item: item,
                                          index: runningIndex++,
                                          selected:
                                              (runningIndex - 1) == _activeIndex,
                                          icon: _categoryIcon(item.category),
                                          iconColor: _categoryColor(
                                            colors,
                                            item.category,
                                          ),
                                          onHover: (idx) =>
                                              setState(() => _activeIndex = idx),
                                          onTap: () {
                                            widget.onExecute(item);
                                            widget.onClose();
                                          },
                                        ),
                                    ],
                                ],
                              ),
                            ),
                    ),
                    // Footer
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: metrics.sp16,
                        vertical: metrics.sp8,
                      ),
                      decoration: BoxDecoration(
                        color: colors.bgSurface,
                        border: Border(
                          top: BorderSide(color: colors.borderSubtle),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '↑↓ Navigate · Enter to open',
                            style: typo.micro,
                          ),
                          Text('Cmd+K', style: typo.micro),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PaletteRow extends StatelessWidget {
  const _PaletteRow({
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
                _KbdTag(label: item.shortcut!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _KbdTag extends StatelessWidget {
  const _KbdTag({required this.label});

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
