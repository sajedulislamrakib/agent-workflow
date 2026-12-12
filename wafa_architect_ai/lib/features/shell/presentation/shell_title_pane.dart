import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/macos_actions.dart';
import '../../../core/widgets/widgets.dart';
import '../../engine/application/engine_controller.dart';
import '../../engine/application/model_router_controller.dart';
import '../../orchestrator/presentation/auto_plan_dialog.dart';
import '../../orchestrator/presentation/orchestrator_inspector_dialog.dart';
import '../../sessions/application/sessions_controller.dart';
import '../../workspace/application/workspace_controller.dart';
import '../../workspace/presentation/project_header_bar.dart';
import '../../workspace/presentation/slide_over_inspector.dart';
import '../../agile/presentation/sprint_queue_pill.dart';
import '../../workspace/presentation/worktree_pill.dart';
import '../application/layout_controller.dart';
import 'command_palette_dialog.dart';
import 'shell_palette_actions.dart';
import 'shell_project_actions.dart';
import 'title_bar.dart';

/// Title bar pane with narrow watches: session title/id, engine status,
/// and router selection are derived via `select`, so streaming message
/// updates never rebuild the bar.
class ShellTitleBarPane extends ConsumerWidget {
  const ShellTitleBarPane({
    super.key,
    required this.onNewSession,
    required this.onOpenCommandPalette,
    required this.onToggleTheme,
    required this.onCloseSlideOver,
  });

  final VoidCallback onNewSession;
  final VoidCallback onOpenCommandPalette;
  final VoidCallback onToggleTheme;
  final VoidCallback onCloseSlideOver;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionMeta = ref.watch(
      sessionsControllerProvider.select(
        (s) => (s.activeSession?.id, s.activeSession?.title),
      ),
    );
    final engineConnected = ref.watch(
      engineControllerProvider.select((e) => e.isConnected),
    );
    final modelContext = ref.watch(modelContextProvider);
    final router = ref.watch(
      modelRouterControllerProvider.select(
        (s) => (s.models, s.activeOverrideId, s.favoriteModelIds),
      ),
    );
    final layout = ref.watch(layoutControllerProvider);
    final layoutNotifier = ref.read(layoutControllerProvider.notifier);
    final toastNotifier = ref.read(toastControllerProvider.notifier);
    final routerNotifier = ref.read(modelRouterControllerProvider.notifier);

    return WafaTitleBar(
      sessionTitle: sessionMeta.$2 ?? 'New Session',
      onRenameSession: (next) {
        final id = sessionMeta.$1;
        if (id != null) {
          ref.read(sessionsControllerProvider.notifier).renameSession(id, next);
        }
      },
      engineConnected: engineConnected,
      onRetryEngine: () {
        unawaited(
          ref.read(engineControllerProvider.notifier).retryConnection().then((
            _,
          ) {
            final connected = ref.read(engineControllerProvider).isConnected;
            final endpoint = ref.read(modelContextProvider).endpoint;
            toastNotifier.push(
              connected
                  ? 'Reconnected to Local Engine • $endpoint'
                  : 'Local Engine still unreachable at $endpoint',
              connected ? WafaToastTone.success : WafaToastTone.error,
            );
          }),
        );
      },
      modelContext: modelContext,
      onUpdateModelContext: (next) {
        ref.read(modelContextProvider.notifier).update(next);
        toastNotifier.push('Context set to ${next.model} • ${next.stack}');
      },
      routerModels: router.$1,
      activeModelId: router.$2,
      favoriteModelIds: router.$3,
      onToggleFavorite: routerNotifier.toggleFavorite,
      onSelectModel: routerNotifier.selectModel,
      sidebarOpen: layout.leftOpen,
      onToggleSidebar: layoutNotifier.toggleSidebar,
      explorerOpen: layout.rightOpen,
      onToggleExplorer: () {
        final nextOpen = !layout.rightOpen;
        if (nextOpen) onCloseSlideOver();
        layoutNotifier.setExplorerOpen(nextOpen);
      },
      onNewSession: onNewSession,
      onOpenCommandPalette: onOpenCommandPalette,
      isDarkMode: Theme.of(context).brightness == Brightness.dark,
      onToggleTheme: onToggleTheme,
    );
  }
}

/// Project header pane (path pill, backend chip, header pills).
class ShellProjectHeaderPane extends ConsumerWidget {
  const ShellProjectHeaderPane({
    super.key,
    required this.projectActions,
    required this.onSelectFolder,
  });

  final ShellProjectActions projectActions;
  final VoidCallback onSelectFolder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final header = ref.watch(
      workspaceControllerProvider.select(
        (w) => (w.activeProjectPath, w.backendInfo, w.isOpeningProject),
      ),
    );
    final wsNotifier = ref.read(workspaceControllerProvider.notifier);
    return ProjectHeaderBar(
      activeProjectPath: header.$1,
      backendInfo: header.$2,
      isLoading: header.$3,
      onSelectFolder: onSelectFolder,
      onCopyPath: projectActions.copyProjectPath,
      onRefresh: () => unawaited(wsNotifier.refreshProjectTree()),
      worktreePill: const WorktreePill(),
      sprintQueuePill: const SprintQueuePill(),
      onAutoPlan: () => showDialog<void>(
        context: context,
        builder: (_) => const AutoPlanDialog(),
      ),
      onOpenOrchestrator: () => showOrchestratorInspectorDialog(context),
    );
  }
}

/// Slide-over inspector pane (only relevant when the explorer is closed).
class ShellSlideOverPane extends ConsumerWidget {
  const ShellSlideOverPane({
    super.key,
    required this.open,
    required this.onClose,
    required this.projectActions,
  });

  final bool open;
  final VoidCallback onClose;
  final ShellProjectActions projectActions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wsState = ref.watch(workspaceControllerProvider);
    final layout = ref.watch(layoutControllerProvider);
    final wsNotifier = ref.read(workspaceControllerProvider.notifier);
    final toastNotifier = ref.read(toastControllerProvider.notifier);
    return SlideOverInspectorDrawer(
      open: open && !layout.rightOpen,
      workspaces: wsState.workspaces,
      openTabs: wsState.openTabs,
      activeTabPath: wsState.activeTabPath,
      wrapLines: wsState.wrapLines,
      fontSize: wsState.codeFontSize,
      onClose: onClose,
      onSelectTab: wsNotifier.selectTab,
      onCloseTab: wsNotifier.closeTab,
      onToggleWrapLines: wsNotifier.toggleWrapLines,
      onChangeFontSize: wsNotifier.changeFontSize,
      onCopyCode: (code, name) {
        unawaited(MacOsActions.copyToClipboard(code));
        toastNotifier.push('Copied $name to clipboard', WafaToastTone.success);
      },
      onOpenInVsCode: (ws, path) =>
          unawaited(projectActions.openInVsCode(ws, path)),
    );
  }
}

/// Command palette pane: reads fresh session/workspace lists on each
/// open instead of pinning them in the shell's build.
class ShellCommandPalettePane extends ConsumerWidget {
  const ShellCommandPalettePane({
    super.key,
    required this.open,
    required this.onClose,
    required this.onExecute,
  });

  final bool open;
  final VoidCallback onClose;
  final ValueChanged<CommandPaletteResult> onExecute;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessions = ref.watch(
      sessionsControllerProvider.select((s) => s.sessions),
    );
    final workspaces = ref.watch(
      workspaceControllerProvider.select((w) => w.workspaces),
    );
    return CommandPaletteDialog(
      open: open,
      sessions: sessions,
      workspaces: workspaces,
      actions: kShellPaletteActions,
      onClose: onClose,
      onExecute: onExecute,
    );
  }
}
