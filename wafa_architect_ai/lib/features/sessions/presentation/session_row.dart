import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/session_models.dart';

/// Individual session item row with 2px sky selection bar, stack chip,
/// inline rename field, and hover actions (Pin, Rename, Delete).
class SessionRow extends StatefulWidget {
  const SessionRow({
    super.key,
    required this.session,
    required this.selected,
    required this.onSelect,
    required this.onTogglePin,
    required this.onRename,
    required this.onDelete,
  });

  final SessionItem session;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onTogglePin;
  final ValueChanged<String> onRename;
  final VoidCallback onDelete;

  @override
  State<SessionRow> createState() => _SessionRowState();
}

class _SessionRowState extends State<SessionRow> {
  bool _hovered = false;
  bool _focused = false;
  bool _renaming = false;

  late final TextEditingController _renameController = TextEditingController(
    text: widget.session.title,
  );
  final FocusNode _renameFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _renameFocus.addListener(() {
      if (!_renameFocus.hasFocus && _renaming) {
        _commitRename();
      }
    });
  }

  @override
  void didUpdateWidget(covariant SessionRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session.title != widget.session.title && !_renaming) {
      _renameController.text = widget.session.title;
    }
  }

  @override
  void dispose() {
    _renameController.dispose();
    _renameFocus.dispose();
    super.dispose();
  }

  void _startRename() {
    setState(() {
      _renaming = true;
      _renameController.text = widget.session.title;
      _renameController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _renameController.text.length,
      );
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _renameFocus.requestFocus();
    });
  }

  void _commitRename() {
    final cleaned = _renameController.text.trim();
    if (cleaned.isNotEmpty && cleaned != widget.session.title) {
      widget.onRename(cleaned);
    }
    if (mounted) {
      setState(() => _renaming = false);
    }
  }

  void _cancelRename() {
    _renameController.text = widget.session.title;
    setState(() => _renaming = false);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final session = widget.session;

    if (_renaming) {
      return Container(
        margin: EdgeInsets.only(bottom: metrics.sp4 / 2),
        padding: EdgeInsets.all(metrics.sp4 + metrics.sp4 / 2),
        decoration: BoxDecoration(
          color: colors.bgSelected,
          borderRadius: BorderRadius.circular(metrics.radiusSmall),
        ),
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): _cancelRename,
          },
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: metrics.sp8,
              vertical: metrics.sp4,
            ),
            decoration: BoxDecoration(
              color: colors.bgElevated,
              borderRadius: BorderRadius.circular(metrics.radiusSmall),
              border: Border.all(
                color: colors.accentSky,
                width: metrics.borderWidth,
              ),
            ),
            child: TextField(
              controller: _renameController,
              focusNode: _renameFocus,
              onSubmitted: (_) => _commitRename(),
              style: typo.small.copyWith(color: colors.textPrimary),
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ),
      );
    }

    final bg = widget.selected
        ? colors.bgSelected
        : _hovered
        ? colors.bgHover
        : Colors.transparent;
    final titleColor = widget.selected || _hovered
        ? colors.textPrimary
        : colors.textSecondary;
    final showActions = _hovered || _focused;

    return Padding(
      padding: EdgeInsets.only(bottom: metrics.sp4 / 2),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: FocusableActionDetector(
          onShowFocusHighlight: (v) => setState(() => _focused = v),
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                widget.onSelect();
                return null;
              },
            ),
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onSelect,
            child: Stack(
              children: [
                AnimatedContainer(
                  duration: metrics.motionOrZero(
                    context,
                    metrics.motionStandard,
                  ),
                  curve: Curves.easeOut,
                  padding: EdgeInsets.symmetric(
                    horizontal: metrics.sp8 + metrics.sp4 / 2,
                    vertical: metrics.sp8,
                  ),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(metrics.radiusSmall),
                    border: _focused
                        ? Border.all(
                            color: colors.accentSky,
                            width: metrics.borderWidth,
                          )
                        : null,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(
                          right: showActions ? metrics.sp32 * 2 : 0,
                        ),
                        child: Row(
                          children: [
                            if (session.pinned) ...[
                              Icon(
                                LucideIcons.pin,
                                size: metrics.sp12,
                                color: colors.accentSky,
                              ),
                              SizedBox(width: metrics.sp4 + metrics.sp4 / 2),
                            ],
                            Expanded(
                              child: Text(
                                session.title,
                                style: typo.bodyMedium.copyWith(
                                  color: titleColor,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: metrics.sp4),
                      Row(
                        children: [
                          WafaChip(
                            label: session.stack,
                            tone: widget.selected
                                ? WafaChipTone.sky
                                : WafaChipTone.neutral,
                          ),
                          SizedBox(width: metrics.sp8),
                          Text(
                            session.displayTime,
                            style: typo.micro.copyWith(
                              color: colors.textMuted,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (widget.selected)
                  Positioned(
                    left: 0,
                    top: metrics.sp4 + metrics.sp4 / 2,
                    bottom: metrics.sp4 + metrics.sp4 / 2,
                    child: Container(
                      width: metrics.accentBarWidth,
                      decoration: BoxDecoration(
                        color: colors.accentSky,
                        borderRadius: BorderRadius.horizontal(
                          right: Radius.circular(metrics.accentBarWidth),
                        ),
                      ),
                    ),
                  ),
                if (showActions)
                  Positioned(
                    right: metrics.sp4 + metrics.sp4 / 2,
                    top: metrics.sp4 + metrics.sp4 / 2,
                    child: Container(
                      padding: EdgeInsets.all(metrics.sp4 / 2),
                      decoration: BoxDecoration(
                        color: colors.bgHover.withValues(alpha: 0.95),
                        borderRadius: BorderRadius.circular(
                          metrics.radiusSmall,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _RowActionIcon(
                            icon: LucideIcons.pin,
                            tooltip: session.pinned ? 'Unpin' : 'Pin',
                            semanticLabel:
                                '${session.pinned ? 'Unpin' : 'Pin'} ${session.title}',
                            color: session.pinned
                                ? colors.accentSky
                                : colors.textMuted,
                            hoverColor: colors.textPrimary,
                            onTap: widget.onTogglePin,
                          ),
                          _RowActionIcon(
                            icon: LucideIcons.pencil,
                            tooltip: 'Rename',
                            semanticLabel: 'Rename ${session.title}',
                            color: colors.textMuted,
                            hoverColor: colors.textPrimary,
                            onTap: _startRename,
                          ),
                          _RowActionIcon(
                            icon: LucideIcons.trash2,
                            tooltip: 'Delete',
                            semanticLabel: 'Delete ${session.title}',
                            color: colors.textMuted,
                            hoverColor: colors.statusError,
                            onTap: widget.onDelete,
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
    );
  }
}

class _RowActionIcon extends StatefulWidget {
  const _RowActionIcon({
    required this.icon,
    required this.tooltip,
    required this.semanticLabel,
    required this.color,
    required this.hoverColor,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final String semanticLabel;
  final Color color;
  final Color hoverColor;
  final VoidCallback onTap;

  @override
  State<_RowActionIcon> createState() => _RowActionIconState();
}

class _RowActionIconState extends State<_RowActionIcon> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;

    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: Tooltip(
        message: widget.tooltip,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            onTap: widget.onTap,
            child: Container(
              padding: EdgeInsets.all(metrics.sp4),
              decoration: BoxDecoration(
                color: _hovered ? colors.bgSelected : Colors.transparent,
                borderRadius: BorderRadius.circular(metrics.radiusSmall),
              ),
              child: Icon(
                widget.icon,
                size: metrics.sp12,
                color: _hovered ? widget.hoverColor : widget.color,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
