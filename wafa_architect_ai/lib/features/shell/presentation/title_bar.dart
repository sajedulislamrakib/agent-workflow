import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:window_manager/window_manager.dart';

import '../../../core/constants/layout_limits.dart';
import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../engine/domain/agent_role.dart';
import '../domain/shell_models.dart';
import 'title_bar_context_popover.dart';

/// Custom 48px macOS title bar with native traffic-light inset, editable session
/// title, engine status pill, context popover, and panel toggles.
class WafaTitleBar extends StatefulWidget {
  const WafaTitleBar({
    super.key,
    required this.sessionTitle,
    required this.onRenameSession,
    required this.engineConnected,
    required this.onRetryEngine,
    required this.modelContext,
    required this.onUpdateModelContext,
    required this.sidebarOpen,
    required this.onToggleSidebar,
    required this.explorerOpen,
    required this.onToggleExplorer,
    required this.onNewSession,
    required this.onOpenCommandPalette,
    this.isDarkMode = true,
    this.onToggleTheme,
    this.routerModels = const [],
    this.activeModelId,
    this.onSelectModel,
    this.favoriteModelIds = const {},
    this.onToggleFavorite,
  });

  final String sessionTitle;
  final ValueChanged<String> onRenameSession;
  final bool engineConnected;
  final VoidCallback onRetryEngine;
  final ModelContextConfig modelContext;
  final ValueChanged<ModelContextConfig> onUpdateModelContext;
  final bool sidebarOpen;
  final VoidCallback onToggleSidebar;
  final bool explorerOpen;
  final VoidCallback onToggleExplorer;
  final VoidCallback onNewSession;
  final VoidCallback onOpenCommandPalette;
  final bool isDarkMode;
  final VoidCallback? onToggleTheme;
  final List<RouterModel> routerModels;
  final String? activeModelId;

  /// `null` = Auto Smart Routing (`POST /api/models/select {"modelId": null}`).
  final ValueChanged<String?>? onSelectModel;
  final Set<String> favoriteModelIds;
  final ValueChanged<String>? onToggleFavorite;

  @override
  State<WafaTitleBar> createState() => _WafaTitleBarState();
}

class _WafaTitleBarState extends State<WafaTitleBar> {
  bool _editingTitle = false;
  late final TextEditingController _titleController = TextEditingController(
    text: widget.sessionTitle,
  );
  final FocusNode _titleFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _titleFocus.addListener(() {
      if (!_titleFocus.hasFocus && _editingTitle) {
        _commitTitle();
      }
    });
  }

  @override
  void didUpdateWidget(covariant WafaTitleBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sessionTitle != widget.sessionTitle && !_editingTitle) {
      _titleController.text = widget.sessionTitle;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  void _startEditing() {
    setState(() {
      _editingTitle = true;
      _titleController.text = widget.sessionTitle;
      _titleController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _titleController.text.length,
      );
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _titleFocus.requestFocus();
    });
  }

  void _commitTitle() {
    final cleaned = _titleController.text.trim();
    if (cleaned.isNotEmpty && cleaned != widget.sessionTitle) {
      widget.onRenameSession(cleaned);
    } else {
      _titleController.text = widget.sessionTitle;
    }
    if (mounted) {
      setState(() => _editingTitle = false);
    }
  }

  void _cancelEditing() {
    _titleController.text = widget.sessionTitle;
    setState(() => _editingTitle = false);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final isMacOS = !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;

    final bar = Container(
      height: metrics.titleBarHeight,
      padding: EdgeInsets.symmetric(horizontal: metrics.sp12 + metrics.sp4 / 2),
      decoration: BoxDecoration(
        color: colors.bgBase,
        border: Border(
          bottom: BorderSide(
            color: colors.borderSubtle,
            width: metrics.borderWidth,
          ),
        ),
      ),
      child: Row(
        children: [
          if (isMacOS) const SizedBox(width: LayoutLimits.macTrafficLightInset),
          WafaButton(
            variant: WafaButtonVariant.icon,
            active: widget.sidebarOpen,
            icon: LucideIcons.panelLeft,
            tooltip: 'Toggle Sidebar',
            shortcut: 'Cmd+B',
            semanticLabel: widget.sidebarOpen ? 'Hide Sidebar' : 'Show Sidebar',
            onPressed: widget.onToggleSidebar,
          ),
          SizedBox(width: metrics.sp8),
          Container(
            width: metrics.borderWidth,
            height: metrics.sp16,
            color: colors.borderSubtle,
          ),
          SizedBox(width: metrics.sp8),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: _editingTitle
                  ? _TitleEditor(
                      controller: _titleController,
                      focusNode: _titleFocus,
                      onSubmit: _commitTitle,
                      onCancel: _cancelEditing,
                    )
                  : _SessionTitleButton(
                      key: const Key('title-bar-session-title'),
                      title: widget.sessionTitle,
                      style: typo.bodyMedium,
                      onTap: _startEditing,
                    ),
            ),
          ),
          SizedBox(width: metrics.sp12),
          ConstrainedBox(
            // At the 1200px minimum window the full status sentence crowds
            // the title bar; cap the pill so its label ellipsizes instead
            // of overflowing the Row.
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width < 1400
                  ? metrics.sp32 * 6
                  : metrics.sp32 * 12,
            ),
            child: WafaStatusPill(
              connected: widget.engineConnected,
              label: widget.engineConnected
                  ? 'Connected to Local Engine • ${widget.modelContext.endpoint}'
                  : 'Engine offline',
              onRetry: widget.onRetryEngine,
            ),
          ),
          SizedBox(width: metrics.sp8),
          TitleBarContextPopover(
            modelContext: widget.modelContext,
            onUpdate: widget.onUpdateModelContext,
            routerModels: widget.routerModels,
            activeModelId: widget.activeModelId,
            onSelectModel: widget.onSelectModel,
            favoriteModelIds: widget.favoriteModelIds,
            onToggleFavorite: widget.onToggleFavorite,
          ),
          SizedBox(width: metrics.sp12),
          WafaButton(
            variant: WafaButtonVariant.icon,
            icon: widget.isDarkMode ? LucideIcons.sun : LucideIcons.moon,
            tooltip: widget.isDarkMode
                ? 'Switch to Light Theme'
                : 'Switch to Dark Theme',
            shortcut: 'Cmd+Shift+L',
            semanticLabel: widget.isDarkMode
                ? 'Switch to Light Theme'
                : 'Switch to Dark Theme',
            onPressed: widget.onToggleTheme,
          ),
          SizedBox(width: metrics.sp4 + metrics.sp4 / 2),
          WafaButton(
            variant: WafaButtonVariant.icon,
            icon: LucideIcons.command,
            tooltip: 'Command Palette',
            shortcut: 'Cmd+K',
            semanticLabel: 'Open Command Palette',
            onPressed: widget.onOpenCommandPalette,
          ),
          SizedBox(width: metrics.sp4 + metrics.sp4 / 2),
          WafaButton(
            variant: WafaButtonVariant.primary,
            compact: true,
            icon: LucideIcons.plus,
            label: 'New Session',
            tooltip: 'New Session',
            shortcut: 'Cmd+N',
            onPressed: widget.onNewSession,
          ),
          SizedBox(width: metrics.sp4 + metrics.sp4 / 2),
          WafaButton(
            variant: WafaButtonVariant.icon,
            active: widget.explorerOpen,
            icon: LucideIcons.panelRight,
            tooltip: 'Toggle Explorer',
            shortcut: 'Cmd+\\',
            semanticLabel: widget.explorerOpen
                ? 'Hide Workspace Explorer'
                : 'Show Workspace Explorer',
            onPressed: widget.onToggleExplorer,
          ),
        ],
      ),
    );

    if (isMacOS) {
      return DragToMoveArea(child: bar);
    }
    return bar;
  }
}

class _TitleEditor extends StatelessWidget {
  const _TitleEditor({
    required this.controller,
    required this.focusNode,
    required this.onSubmit,
    required this.onCancel,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onSubmit;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): onCancel},
      child: Container(
        width: metrics.sp32 * 7 + metrics.sp16,
        height: metrics.compactHeight,
        padding: EdgeInsets.symmetric(horizontal: metrics.sp8),
        decoration: BoxDecoration(
          color: colors.bgElevated,
          borderRadius: BorderRadius.circular(metrics.radiusSmall),
          border: Border.all(
            color: colors.accentSky,
            width: metrics.borderWidth,
          ),
        ),
        alignment: Alignment.centerLeft,
        child: TextField(
          key: const Key('title-bar-rename-field'),
          controller: controller,
          focusNode: focusNode,
          onSubmitted: (_) => onSubmit(),
          style: typo.bodyMedium.copyWith(color: colors.textPrimary),
          decoration: const InputDecoration(
            isDense: true,
            border: InputBorder.none,
            contentPadding: EdgeInsets.zero,
          ),
        ),
      ),
    );
  }
}

class _SessionTitleButton extends StatefulWidget {
  const _SessionTitleButton({
    super.key,
    required this.title,
    required this.style,
    required this.onTap,
  });

  final String title;
  final TextStyle style;
  final VoidCallback onTap;

  @override
  State<_SessionTitleButton> createState() => _SessionTitleButtonState();
}

class _SessionTitleButtonState extends State<_SessionTitleButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;

    return Tooltip(
      message: 'Click to rename session',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: metrics.motionOrZero(context, metrics.motionFast),
            constraints: BoxConstraints(maxWidth: metrics.sp32 * 8),
            padding: EdgeInsets.symmetric(
              horizontal: metrics.sp8,
              vertical: metrics.sp4,
            ),
            decoration: BoxDecoration(
              color: _hovered ? colors.bgHover : Colors.transparent,
              borderRadius: BorderRadius.circular(metrics.radiusSmall),
            ),
            child: Text(
              widget.title,
              style: widget.style,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    );
  }
}
