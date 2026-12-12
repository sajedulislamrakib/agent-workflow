import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/utils/macos_actions.dart';
import '../../../core/widgets/widgets.dart';
import '../../engine/application/engine_controller.dart';
import '../../sessions/application/sessions_controller.dart';
import '../../portfolio/presentation/portfolio_cards_view.dart';
import '../../sessions/presentation/sessions_sidebar.dart';
import '../../workspace/application/workspace_controller.dart';
import '../../workspace/presentation/right_panel.dart';
import '../application/layout_controller.dart';
import 'shell_project_actions.dart';

/// Left sidebar pane. Watches session summaries only: streaming token
/// flushes change message bodies, which must not rebuild the sidebar.
/// The built [SessionsSidebar] is memoized by a summary signature and
/// the identical widget instance is returned while it is unchanged, so
/// the framework skips the whole subtree on unrelated rebuilds.
class ShellSessionsPane extends ConsumerStatefulWidget {
  const ShellSessionsPane({
    super.key,
    required this.searchController,
    required this.searchFocusNode,
    required this.onNewSession,
    required this.onOpenSettings,
    this.portfolioCategory,
  });

  /// Non-null in coding portals: enables the Projects tab in the left rail.
  final String? portfolioCategory;
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final VoidCallback onNewSession;
  final VoidCallback onOpenSettings;

  @override
  ConsumerState<ShellSessionsPane> createState() => _ShellSessionsPaneState();
}

class _ShellSessionsPaneState extends ConsumerState<ShellSessionsPane> {
  String? _signature;
  Widget? _cached;
  bool _showProjects = false;

  String _signatureFor(SessionsState state, bool engineChecking) {
    final buffer = StringBuffer()
      ..write(_showProjects ? 'projects' : 'chat')
      ..write('|')
      ..write(widget.portfolioCategory ?? '')
      ..write(state.activeSessionId)
      ..write('|')
      ..write(state.searchQuery)
      ..write('|')
      ..write(state.loadingSessionId)
      ..write('|')
      ..write(engineChecking);
    for (final s in state.sessions) {
      buffer
        ..write('|')
        ..write(s.id)
        ..write(':')
        ..write(s.title)
        ..write(':')
        ..write(s.updatedAt.millisecondsSinceEpoch)
        ..write(':')
        ..write(s.pinned ? 1 : 0)
        ..write(':')
        ..write(s.displayTime)
        ..write(':')
        ..write(s.activeProjectPath);
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(sessionsControllerProvider);
    final engineChecking = ref.watch(
      engineControllerProvider.select((e) => e.isChecking && !e.isConnected),
    );
    final signature = _signatureFor(state, engineChecking);
    if (signature == _signature && _cached != null) return _cached!;

    final notifier = ref.read(sessionsControllerProvider.notifier);
    _signature = signature;
    final body = _showProjects && widget.portfolioCategory != null
        ? PortfolioCardsView(
            key: const Key('pane-projects'),
            category: widget.portfolioCategory!,
          )
        : SessionsSidebar(
      key: const Key('pane-sidebar'),
      sessions: state.sessions,
      activeSessionId: state.activeSession?.id,
      searchController: widget.searchController,
      searchFocusNode: widget.searchFocusNode,
      searchQuery: state.searchQuery,
      onSearchChanged: notifier.setSearchQuery,
      onSelectSession: notifier.selectSession,
      onNewSession: widget.onNewSession,
      onTogglePin: notifier.togglePin,
      onRenameSession: notifier.renameSession,
      onDeleteSession: (id) {
        notifier.deleteSession(id);
        unawaited(
          ref.read(agentRepositoryProvider).resetSession(sessionId: id),
        );
        ref.read(toastControllerProvider.notifier).push('Session deleted');
      },
      onOpenSettings: widget.onOpenSettings,
      isLoading: engineChecking,
    );
    _cached = widget.portfolioCategory == null
        ? body
        : Column(
            children: [
              _RailTabBar(
                showProjects: _showProjects,
                category: widget.portfolioCategory!,
                onSelect: (showProjects) =>
                    setState(() => _showProjects = showProjects),
              ),
              Expanded(child: body),
            ],
          );
    return _cached!;
  }
}

/// Right explorer pane. Rebuilds only when workspace/layout state it
/// renders actually changes — never on chat streaming updates.
class ShellExplorerPane extends ConsumerWidget {
  const ShellExplorerPane({super.key, required this.projectActions});

  final ShellProjectActions projectActions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wsState = ref.watch(workspaceControllerProvider);
    final layout = ref.watch(layoutControllerProvider);
    final engineChecking = ref.watch(
      engineControllerProvider.select((e) => e.isChecking && !e.isConnected),
    );
    final wsNotifier = ref.read(workspaceControllerProvider.notifier);
    final layoutNotifier = ref.read(layoutControllerProvider.notifier);
    final toastNotifier = ref.read(toastControllerProvider.notifier);

    return RightPanel(
      key: const Key('pane-explorer'),
      viewMode: layout.rightViewMode,
      splitRatio: layout.rightSplitRatio,
      workspaces: wsState.workspaces,
      activeWorkspaceId: wsState.activeWorkspaceId,
      expandedFolders: wsState.expandedFolders,
      openTabs: wsState.openTabs,
      activeTabPath: wsState.activeTabPath,
      wrapLines: wsState.wrapLines,
      fontSize: wsState.codeFontSize,
      isLoading: engineChecking,
      onChangeViewMode: layoutNotifier.setRightViewMode,
      onChangeSplitRatio: layoutNotifier.setRightSplitRatio,
      onSelectWorkspace: wsNotifier.selectWorkspace,
      onToggleFolder: wsNotifier.toggleFolder,
      onOpenFile: (wsId, path) =>
          unawaited(projectActions.openFile(wsId, path)),
      onSelectTab: wsNotifier.selectTab,
      onCloseTab: wsNotifier.closeTab,
      onToggleWrapLines: wsNotifier.toggleWrapLines,
      onChangeFontSize: wsNotifier.changeFontSize,
      onRefreshWorkspace: () {
        unawaited(wsNotifier.refresh());
        toastNotifier.push('Refreshed workspace file index');
      },
      onScaffoldFirstWorkspace: () {
        unawaited(wsNotifier.refresh());
        toastNotifier.push('Loaded workspace', WafaToastTone.success);
      },
      onCopyCode: (code, name) {
        unawaited(MacOsActions.copyToClipboard(code));
        toastNotifier.push('Copied $name to clipboard', WafaToastTone.success);
      },
      onCopyPath: (ws, node) {
        final fullPath = '${ws.rootPath}/${node.path}';
        unawaited(MacOsActions.copyToClipboard(fullPath));
        toastNotifier.push('Copied path: ${node.path}', WafaToastTone.success);
      },
      onRevealInFinder: (ws, node) =>
          unawaited(projectActions.revealInFinder(ws, node)),
      onOpenInVsCode: (ws, path) =>
          unawaited(projectActions.openInVsCode(ws, path)),
    );
  }
}


/// Segmented Chat | Projects switcher at the top of the left rail
/// (coding portals only). Track + raised selected pill; local state —
/// switching never rebuilds the chat canvas.
class _RailTabBar extends StatelessWidget {
  const _RailTabBar({
    required this.showProjects,
    required this.category,
    required this.onSelect,
  });

  final bool showProjects;
  final String category;
  final ValueChanged<bool> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    return Padding(
      padding: EdgeInsets.fromLTRB(metrics.sp12, metrics.sp12, metrics.sp12, metrics.sp8),
      child: Container(
        padding: EdgeInsets.all(metrics.sp4),
        decoration: BoxDecoration(
          color: colors.bgElevated,
          borderRadius: BorderRadius.circular(metrics.radiusMedium),
          border: Border.all(color: colors.borderSubtle),
        ),
        child: Row(
          children: [
            Expanded(
              child: _tab(context, label: 'Chat', selected: !showProjects,
                  onTap: () => onSelect(false)),
            ),
            SizedBox(width: metrics.sp4),
            Expanded(
              child: _tab(context, label: '$category Projects',
                  selected: showProjects, onTap: () => onSelect(true)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tab(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(metrics.radiusSmall),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: metrics.sp8,
            vertical: metrics.sp4 + metrics.sp4 / 2,
          ),
          decoration: BoxDecoration(
            color: selected ? colors.bgSurface : Colors.transparent,
            borderRadius: BorderRadius.circular(metrics.radiusSmall),
            border: selected
                ? Border.all(color: colors.borderStrong)
                : Border.all(color: Colors.transparent),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: colors.textPrimary.withValues(alpha: 0.06),
                      blurRadius: 4,
                      offset: Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: typo.uiLabel.copyWith(
              color: selected ? colors.textPrimary : colors.textMuted,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}
