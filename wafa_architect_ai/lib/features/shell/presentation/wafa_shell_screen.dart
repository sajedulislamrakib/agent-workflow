import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:multi_split_view/multi_split_view.dart';

import '../../../core/constants/layout_limits.dart';
import '../../../core/constants/wafa_shortcuts.dart';
import '../../../core/theme/wafa_theme.dart';
import '../../../core/utils/macos_actions.dart';
import '../../../core/widgets/widgets.dart';
import '../../chat/application/chat_controller.dart';
import '../../chat/domain/chat_models.dart';
import '../../chat/presentation/chat_canvas.dart';
import '../../engine/application/engine_controller.dart';
import '../../sessions/application/sessions_controller.dart';
import '../../sessions/data/mock_session_repository.dart';
import '../../sessions/domain/session_models.dart';
import '../../sessions/presentation/sessions_sidebar.dart';
import '../../workspace/application/workspace_controller.dart';
import '../../workspace/domain/workspace_models.dart';
import '../../workspace/presentation/right_panel.dart';
import '../../workspace/presentation/slide_over_inspector.dart';
import '../application/layout_controller.dart';
import '../application/state_preset_controller.dart';
import '../application/theme_controller.dart';
import '../domain/shell_models.dart';
import 'command_palette_dialog.dart';
import 'settings_modal.dart';
import 'state_switcher_popover.dart';
import 'title_bar.dart';

/// Main three-pane macOS desktop workspace shell with keyboard shortcuts,
/// persisted pane sizes, Cmd+K Command Palette, 11 debug state presets,
/// slide-over inspector, and non-blocking toast overlay.
class WafaShellScreen extends ConsumerStatefulWidget {
  const WafaShellScreen({super.key});

  @override
  ConsumerState<WafaShellScreen> createState() => _WafaShellScreenState();
}

class _WafaShellScreenState extends ConsumerState<WafaShellScreen> {
  late final MultiSplitViewController _splitController;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  bool _slideOverOpen = false;
  bool _commandPaletteOpen = false;
  bool _settingsOpen = false;
  bool _stateSwitcherOpen = false;

  static const List<PaletteActionItem> _paletteActions = [
    PaletteActionItem(
      id: 'new-session',
      label: 'New Session',
      shortcut: 'Cmd+N',
      description: 'Start a fresh architecture thread',
    ),
    PaletteActionItem(
      id: 'toggle-sidebar',
      label: 'Toggle Session Sidebar',
      shortcut: 'Cmd+B',
    ),
    PaletteActionItem(
      id: 'toggle-explorer',
      label: 'Toggle Workspace Explorer',
      shortcut: 'Cmd+\\',
    ),
    PaletteActionItem(
      id: 'open-states',
      label: 'Switch Preview State (11 States)',
      description: 'Test streaming, error, offline, empty & skeleton views',
    ),
    PaletteActionItem(
      id: 'open-settings',
      label: 'Open Settings & Shortcuts',
    ),
    PaletteActionItem(
      id: 'toggle-theme',
      label: 'Toggle Light / Dark Theme',
      shortcut: 'Cmd+Shift+L',
      description: 'Switch between Dark and Light studio themes',
    ),
  ];

  @override
  void initState() {
    super.initState();
    final initial = ref.read(layoutControllerProvider);
    _splitController = MultiSplitViewController(
      areas: _buildAreas(initial, LayoutLimits.minWindowWidth),
    );
  }

  @override
  void dispose() {
    _splitController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  List<Area> _buildAreas(PersistedLayout layout, double availableWidth) {
    final compactViewport = availableWidth < LayoutLimits.minWindowWidth;
    final leftMin = compactViewport ? 140.0 : LayoutLimits.leftMin;
    final rightMin = compactViewport ? 180.0 : LayoutLimits.rightMin;
    final centerMin = compactViewport ? 240.0 : LayoutLimits.centerMin;

    return [
      if (layout.leftOpen)
        Area(
          id: 'sidebar',
          size: layout.leftWidth.clamp(leftMin, LayoutLimits.leftMax),
          min: leftMin,
          max: LayoutLimits.leftMax,
        ),
      Area(
        id: 'canvas',
        flex: 1,
        min: centerMin,
      ),
      if (layout.rightOpen)
        Area(
          id: 'explorer',
          size: layout.rightWidth.clamp(rightMin, LayoutLimits.rightMax),
          min: rightMin,
          max: LayoutLimits.rightMax,
        ),
    ];
  }

  void _syncAreas(PersistedLayout layout, double availableWidth) {
    final desiredIds = [
      if (layout.leftOpen) 'sidebar',
      'canvas',
      if (layout.rightOpen) 'explorer',
    ];
    final currentIds =
        _splitController.areas.map((a) => a.id as String).toList();
    if (desiredIds.join(',') != currentIds.join(',')) {
      _splitController.areas = _buildAreas(layout, availableWidth);
    }
  }

  void _persistSplitSizes() {
    final notifier = ref.read(layoutControllerProvider.notifier);
    for (final area in _splitController.areas) {
      if (area.id == 'sidebar' && area.size != null) {
        notifier.setLeftWidth(area.size!);
      } else if (area.id == 'explorer' && area.size != null) {
        notifier.setRightWidth(area.size!);
      }
    }
  }

  void _createNewSession() {
    ref.read(statePresetProvider.notifier).select(AppStatePreset.idle);
    final wsId = ref.read(workspaceControllerProvider).activeWorkspaceId;
    final newId = ref
        .read(sessionsControllerProvider.notifier)
        .createNewSession(workspaceId: wsId);
    unawaited(
      ref.read(agentRepositoryProvider).resetSession(sessionId: newId),
    );
    ref.read(toastControllerProvider.notifier).push('Started a new session');
  }

  Future<void> _openFile(String workspaceId, String filePath) async {
    await ref
        .read(workspaceControllerProvider.notifier)
        .openFile(workspaceId, filePath);
    final layout = ref.read(layoutControllerProvider);
    if (!layout.rightOpen) {
      setState(() => _slideOverOpen = true);
    } else if (layout.rightViewMode == ExplorerViewMode.tree) {
      ref
          .read(layoutControllerProvider.notifier)
          .setRightViewMode(ExplorerViewMode.split);
    }
  }

  Future<void> _copyActiveFileContents() async {
    final wsState = ref.read(workspaceControllerProvider);
    final tab = wsState.activeTab;
    if (tab == null) return;
    final ws =
        wsState.workspaces.where((w) => w.id == tab.workspaceId).firstOrNull;
    final node = ws != null
        ? WorkspaceTreeUtils.findFileByPath(ws.files, tab.path)
        : null;
    if (node?.content == null) return;
    await MacOsActions.copyToClipboard(node!.content!);
    ref.read(toastControllerProvider.notifier).push(
          'Copied ${node.name} contents (Cmd+Shift+C)',
          WafaToastTone.success,
        );
  }

  Future<void> _handleRevealInFinder(
    WorkspaceProject ws,
    FileNode? node,
  ) async {
    final target = node == null ? ws.rootPath : '${ws.rootPath}/${node.path}';
    final ok = await MacOsActions.revealInFinder(target);
    ref.read(toastControllerProvider.notifier).push(
          ok
              ? 'Revealed ${node?.name ?? ws.name} in Finder'
              : 'Revealed ${node?.name ?? ws.rootPath} in Finder (mock)',
        );
  }

  Future<void> _handleOpenInVsCode(
    WorkspaceProject ws,
    String filePath,
  ) async {
    final fullPath = '${ws.rootPath}/$filePath';
    final ok = await MacOsActions.openInVsCode(fullPath);
    ref.read(toastControllerProvider.notifier).push(
          ok
              ? 'Opened $filePath in Visual Studio Code'
              : 'Opened $filePath in VS Code (mock)',
        );
  }

  void _selectStatePreset(AppStatePreset preset) {
    final chatNotifier = ref.read(chatControllerProvider.notifier);
    final layoutNotifier = ref.read(layoutControllerProvider.notifier);
    final toastNotifier = ref.read(toastControllerProvider.notifier);

    ref.read(statePresetProvider.notifier).select(preset);

    if (preset == AppStatePreset.streaming) {
      chatNotifier.sendPrompt(
        'Walk through the dark-mode contrast ratios and reduced-motion rules for Wafa Architect AI.',
        const ['wafa_architect_ai'],
        activeWorkspaceId: ref.read(workspaceControllerProvider).activeWorkspaceId,
      );
      return;
    }

    chatNotifier.setStreamingOverride(preset == AppStatePreset.toolRunning);

    if (preset == AppStatePreset.longCode) {
      layoutNotifier.setExplorerOpen(true);
      layoutNotifier.setRightWidth(480);
      layoutNotifier.setRightViewMode(ExplorerViewMode.code);
      unawaited(
        _openFile('ws-wafa-architect', 'lib/core/theme/wafa_theme.dart'),
      );
    } else if (preset == AppStatePreset.noWorkspaces) {
      layoutNotifier.setExplorerOpen(true);
      layoutNotifier.setRightViewMode(ExplorerViewMode.split);
    } else if (preset == AppStatePreset.blueprintApproval) {
      ref
          .read(sessionsControllerProvider.notifier)
          .replaceBlueprintInFirstSession(kInitialBlueprint);
    }

    toastNotifier.push('Switched preview state: ${preset.label}');
  }

  void _executePaletteResult(CommandPaletteResult result) {
    final layoutNotifier = ref.read(layoutControllerProvider.notifier);
    switch (result.category) {
      case PaletteCategory.sessions:
        if (result.sessionId != null) {
          ref.read(statePresetProvider.notifier).select(AppStatePreset.idle);
          ref
              .read(sessionsControllerProvider.notifier)
              .selectSession(result.sessionId!);
        }
      case PaletteCategory.workspaces:
        if (result.workspaceId != null) {
          ref.read(statePresetProvider.notifier).select(AppStatePreset.idle);
          ref
              .read(workspaceControllerProvider.notifier)
              .selectWorkspace(result.workspaceId!);
          layoutNotifier.setExplorerOpen(true);
        }
      case PaletteCategory.files:
        if (result.workspaceId != null && result.filePath != null) {
          ref.read(statePresetProvider.notifier).select(AppStatePreset.idle);
          unawaited(_openFile(result.workspaceId!, result.filePath!));
        }
      case PaletteCategory.actions:
        switch (result.actionId) {
          case 'new-session':
            _createNewSession();
          case 'toggle-sidebar':
            layoutNotifier.toggleSidebar();
          case 'toggle-explorer':
            layoutNotifier.toggleExplorer();
          case 'open-states':
            setState(() => _stateSwitcherOpen = true);
          case 'open-settings':
            setState(() => _settingsOpen = true);
          case 'toggle-theme':
            _toggleTheme();
        }
    }
  }

  void _toggleTheme() {
    final brightness = Theme.of(context).brightness;
    ref.read(themeControllerProvider.notifier).toggle(brightness);
    final nextLabel = brightness == Brightness.dark ? 'Light' : 'Dark';
    ref
        .read(toastControllerProvider.notifier)
        .push('Switched to $nextLabel theme');
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final layout = ref.watch(layoutControllerProvider);
    final modelContext = ref.watch(modelContextProvider);
    final toasts = ref.watch(toastControllerProvider);
    final sessionsState = ref.watch(sessionsControllerProvider);
    final chatStreamState = ref.watch(chatControllerProvider);
    final wsState = ref.watch(workspaceControllerProvider);
    final engineHealth = ref.watch(engineControllerProvider);
    final activePreset = ref.watch(statePresetProvider);
    final engineConnected =
        activePreset != AppStatePreset.engineOffline && engineHealth.isConnected;

    final isLoadingPreset = activePreset == AppStatePreset.loadingSkeletons;
    final visibleSessions = activePreset == AppStatePreset.emptySessions
        ? const <SessionItem>[]
        : sessionsState.sessions;
    final visibleWorkspaces = activePreset == AppStatePreset.noWorkspaces
        ? const <WorkspaceProject>[]
        : wsState.workspaces;
    final visibleTabs = activePreset == AppStatePreset.noWorkspaces
        ? const <OpenFileTab>[]
        : wsState.openTabs;

    final activeSession = activePreset == AppStatePreset.emptySessions
        ? null
        : sessionsState.activeSession;
    final presetMessages = buildPresetMessages(activePreset);
    final activeMessages = activePreset == AppStatePreset.emptySessions
        ? const <ChatMessage>[]
        : (presetMessages ?? activeSession?.messages ?? const <ChatMessage>[]);

    final activeWorkspace = visibleWorkspaces
            .where((w) => w.id == wsState.activeWorkspaceId)
            .firstOrNull ??
        visibleWorkspaces.firstOrNull;
    final attachableFilePaths = activeWorkspace != null
        ? WorkspaceTreeUtils.flattenFiles(activeWorkspace.files)
            .take(8)
            .map((f) => f.path)
            .toList(growable: false)
        : const <String>[];

    final layoutNotifier = ref.read(layoutControllerProvider.notifier);
    final sessionsNotifier = ref.read(sessionsControllerProvider.notifier);
    final chatNotifier = ref.read(chatControllerProvider.notifier);
    final wsNotifier = ref.read(workspaceControllerProvider.notifier);
    final toastNotifier = ref.read(toastControllerProvider.notifier);

    return Shortcuts(
      shortcuts: buildWafaShortcuts(),
      child: Actions(
        actions: {
          NewSessionIntent: CallbackAction<NewSessionIntent>(
            onInvoke: (_) {
              _createNewSession();
              return null;
            },
          ),
          ToggleCommandPaletteIntent:
              CallbackAction<ToggleCommandPaletteIntent>(
            onInvoke: (_) {
              setState(() => _commandPaletteOpen = !_commandPaletteOpen);
              return null;
            },
          ),
          ToggleSidebarIntent: CallbackAction<ToggleSidebarIntent>(
            onInvoke: (_) {
              layoutNotifier.toggleSidebar();
              return null;
            },
          ),
          ToggleExplorerIntent: CallbackAction<ToggleExplorerIntent>(
            onInvoke: (_) {
              final nextOpen = !layout.rightOpen;
              if (nextOpen) setState(() => _slideOverOpen = false);
              layoutNotifier.setExplorerOpen(nextOpen);
              return null;
            },
          ),
          FocusSearchIntent: CallbackAction<FocusSearchIntent>(
            onInvoke: (_) {
              layoutNotifier.setSidebarOpen(true);
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _searchFocusNode.requestFocus();
              });
              return null;
            },
          ),
          ApproveBlueprintIntent: CallbackAction<ApproveBlueprintIntent>(
            onInvoke: (_) {
              for (final m in activeMessages) {
                final bp = m.blueprint;
                if (bp != null &&
                    bp.status == BlueprintStatus.awaitingApproval) {
                  if (activePreset == AppStatePreset.blueprintApproval) {
                    ref
                        .read(statePresetProvider.notifier)
                        .select(AppStatePreset.idle);
                  }
                  chatNotifier.approveBlueprint(bp.id);
                  break;
                }
              }
              return null;
            },
          ),
          StopGenerationIntent: CallbackAction<StopGenerationIntent>(
            onInvoke: (_) {
              if (_commandPaletteOpen) {
                setState(() => _commandPaletteOpen = false);
              } else if (_settingsOpen) {
                setState(() => _settingsOpen = false);
              } else if (_stateSwitcherOpen) {
                setState(() => _stateSwitcherOpen = false);
              } else if (_slideOverOpen) {
                setState(() => _slideOverOpen = false);
              } else if (chatStreamState.isStreaming) {
                if (activePreset == AppStatePreset.streaming ||
                    activePreset == AppStatePreset.toolRunning) {
                  ref
                      .read(statePresetProvider.notifier)
                      .select(AppStatePreset.idle);
                }
                chatNotifier.stopGeneration();
              }
              return null;
            },
          ),
          CopyActiveFileIntent: CallbackAction<CopyActiveFileIntent>(
            onInvoke: (_) {
              unawaited(_copyActiveFileContents());
              return null;
            },
          ),
          ToggleThemeIntent: CallbackAction<ToggleThemeIntent>(
            onInvoke: (_) {
              _toggleTheme();
              return null;
            },
          ),
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            backgroundColor: colors.bgBase,
            body: Stack(
              children: [
                Column(
                  children: [
                    WafaTitleBar(
                      sessionTitle: activeSession?.title ?? 'New Session',
                      onRenameSession: (next) {
                        if (activeSession != null) {
                          sessionsNotifier.renameSession(activeSession.id, next);
                        }
                      },
                      engineConnected: engineConnected,
                      onRetryEngine: () {
                        if (activePreset == AppStatePreset.engineOffline) {
                          ref
                              .read(statePresetProvider.notifier)
                              .select(AppStatePreset.idle);
                        }
                        unawaited(
                          ref
                              .read(engineControllerProvider.notifier)
                              .retryConnection()
                              .then((_) {
                            if (!mounted) return;
                            final connected =
                                ref.read(engineControllerProvider).isConnected;
                            toastNotifier.push(
                              connected
                                  ? 'Reconnected to Local Engine • ${modelContext.endpoint}'
                                  : 'Local Engine still unreachable at ${modelContext.endpoint}',
                              connected
                                  ? WafaToastTone.success
                                  : WafaToastTone.error,
                            );
                          }),
                        );
                      },
                      modelContext: modelContext,
                      onUpdateModelContext: (next) {
                        ref.read(modelContextProvider.notifier).update(next);
                        toastNotifier.push(
                          'Context set to ${next.model} • ${next.stack}',
                        );
                      },
                      sidebarOpen: layout.leftOpen,
                      onToggleSidebar: layoutNotifier.toggleSidebar,
                      explorerOpen: layout.rightOpen,
                      onToggleExplorer: () {
                        final nextOpen = !layout.rightOpen;
                        if (nextOpen) setState(() => _slideOverOpen = false);
                        layoutNotifier.setExplorerOpen(nextOpen);
                      },
                      onNewSession: _createNewSession,
                      onOpenCommandPalette: () =>
                          setState(() => _commandPaletteOpen = true),
                      isDarkMode:
                          Theme.of(context).brightness == Brightness.dark,
                      onToggleTheme: _toggleTheme,
                    ),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          _syncAreas(layout, constraints.maxWidth);
                          return MultiSplitViewTheme(
                            data: MultiSplitViewThemeData(
                              dividerThickness: LayoutLimits.dividerThickness,
                              dividerHandleBuffer:
                                  LayoutLimits.dividerHandleBuffer,
                              dividerPainter: DividerPainters.background(
                                color: colors.borderSubtle,
                                highlightedColor:
                                    colors.accentSky.withValues(alpha: 0.5),
                                animationEnabled:
                                    !MediaQuery.disableAnimationsOf(context),
                                animationDuration: metrics.motionFast,
                              ),
                            ),
                            child: MultiSplitView(
                              controller: _splitController,
                              onDividerDragEnd: (_) => _persistSplitSizes(),
                              builder: (context, area) {
                                return switch (area.id) {
                                  'sidebar' => SessionsSidebar(
                                      key: const Key('pane-sidebar'),
                                      sessions: visibleSessions,
                                      activeSessionId: activeSession?.id,
                                      searchController: _searchController,
                                      searchFocusNode: _searchFocusNode,
                                      searchQuery: sessionsState.searchQuery,
                                      onSearchChanged:
                                          sessionsNotifier.setSearchQuery,
                                      onSelectSession: (id) {
                                        ref
                                            .read(statePresetProvider.notifier)
                                            .select(AppStatePreset.idle);
                                        sessionsNotifier.selectSession(id);
                                      },
                                      onNewSession: _createNewSession,
                                      onTogglePin: sessionsNotifier.togglePin,
                                      onRenameSession:
                                          sessionsNotifier.renameSession,
                                      onDeleteSession: (id) {
                                        sessionsNotifier.deleteSession(id);
                                        unawaited(
                                          ref
                                              .read(agentRepositoryProvider)
                                              .resetSession(sessionId: id),
                                        );
                                        toastNotifier.push('Session deleted');
                                      },
                                      onOpenSettings: () =>
                                          setState(() => _settingsOpen = true),
                                      onToggleStateSwitcher: () => setState(
                                        () => _stateSwitcherOpen =
                                            !_stateSwitcherOpen,
                                      ),
                                      hasNonIdlePreset:
                                          activePreset != AppStatePreset.idle,
                                      isLoading: isLoadingPreset,
                                    ),
                                  'explorer' => RightPanel(
                                      key: const Key('pane-explorer'),
                                      viewMode: layout.rightViewMode,
                                      splitRatio: layout.rightSplitRatio,
                                      workspaces: visibleWorkspaces,
                                      activeWorkspaceId:
                                          wsState.activeWorkspaceId,
                                      expandedFolders: wsState.expandedFolders,
                                      openTabs: visibleTabs,
                                      activeTabPath: wsState.activeTabPath,
                                      wrapLines: wsState.wrapLines,
                                      fontSize: wsState.codeFontSize,
                                      isLoading: isLoadingPreset,
                                      onChangeViewMode:
                                          layoutNotifier.setRightViewMode,
                                      onChangeSplitRatio:
                                          layoutNotifier.setRightSplitRatio,
                                      onSelectWorkspace:
                                          wsNotifier.selectWorkspace,
                                      onToggleFolder: wsNotifier.toggleFolder,
                                      onOpenFile: (wsId, path) =>
                                          unawaited(_openFile(wsId, path)),
                                      onSelectTab: wsNotifier.selectTab,
                                      onCloseTab: wsNotifier.closeTab,
                                      onToggleWrapLines:
                                          wsNotifier.toggleWrapLines,
                                      onChangeFontSize:
                                          wsNotifier.changeFontSize,
                                      onRefreshWorkspace: () {
                                        unawaited(wsNotifier.refresh());
                                        toastNotifier.push(
                                          'Refreshed workspace file index',
                                        );
                                      },
                                      onScaffoldFirstWorkspace: () {
                                        ref
                                            .read(statePresetProvider.notifier)
                                            .select(AppStatePreset.idle);
                                        unawaited(wsNotifier.refresh());
                                        toastNotifier.push(
                                          'Loaded workspace',
                                          WafaToastTone.success,
                                        );
                                      },
                                      onCopyCode: (code, name) {
                                        unawaited(
                                          MacOsActions.copyToClipboard(code),
                                        );
                                        toastNotifier.push(
                                          'Copied $name to clipboard',
                                          WafaToastTone.success,
                                        );
                                      },
                                      onCopyPath: (ws, node) {
                                        final fullPath =
                                            '${ws.rootPath}/${node.path}';
                                        unawaited(
                                          MacOsActions.copyToClipboard(fullPath),
                                        );
                                        toastNotifier.push(
                                          'Copied path: ${node.path}',
                                          WafaToastTone.success,
                                        );
                                      },
                                      onRevealInFinder: (ws, node) => unawaited(
                                        _handleRevealInFinder(ws, node),
                                      ),
                                      onOpenInVsCode: (ws, path) => unawaited(
                                        _handleOpenInVsCode(ws, path),
                                      ),
                                    ),
                                  _ => ChatCanvas(
                                      key: const Key('pane-canvas'),
                                      messages: activeMessages,
                                      isStreaming: chatStreamState.isStreaming,
                                      isLoading: isLoadingPreset,
                                      engineConnected: engineConnected,
                                      endpoint: modelContext.endpoint,
                                      activeWorkspaceId:
                                          activeWorkspace?.id ??
                                              'ws-wafa-architect',
                                      activeWorkspaceName:
                                          activeWorkspace?.name,
                                      attachableFilePaths: attachableFilePaths,
                                      onSendPrompt: (prompt, ctx) {
                                        ref
                                            .read(statePresetProvider.notifier)
                                            .select(AppStatePreset.idle);
                                        chatNotifier.sendPrompt(
                                          prompt,
                                          ctx,
                                          activeWorkspaceId:
                                              activeWorkspace?.id ??
                                                  'ws-wafa-architect',
                                        );
                                      },
                                      onStopGeneration:
                                          chatNotifier.stopGeneration,
                                      onApproveBlueprint: (bpId) {
                                        if (activePreset ==
                                            AppStatePreset.blueprintApproval) {
                                          ref
                                              .read(
                                                  statePresetProvider.notifier)
                                              .select(AppStatePreset.idle);
                                        }
                                        chatNotifier.approveBlueprint(bpId);
                                      },
                                      onRequestRevision:
                                          chatNotifier.requestRevision,
                                      onCopyPlan: chatNotifier.copyPlan,
                                      onOpenFile: (wsId, path) =>
                                          unawaited(_openFile(wsId, path)),
                                      onRetryTool: (_) {
                                        ref
                                            .read(statePresetProvider.notifier)
                                            .select(AppStatePreset.idle);
                                        toastNotifier.push(
                                          'Retried Tavily lookup — recovered cleanly',
                                          WafaToastTone.success,
                                        );
                                      },
                                      onRetryEngine: () {
                                        if (activePreset ==
                                            AppStatePreset.engineOffline) {
                                          ref
                                              .read(
                                                  statePresetProvider.notifier)
                                              .select(AppStatePreset.idle);
                                        }
                                        unawaited(
                                          ref
                                              .read(engineControllerProvider
                                                  .notifier)
                                              .retryConnection(),
                                        );
                                      },
                                      onToast: (msg) => toastNotifier.push(
                                        msg,
                                        WafaToastTone.success,
                                      ),
                                    ),
                                };
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
                SlideOverInspectorDrawer(
                  open: _slideOverOpen && !layout.rightOpen,
                  workspaces: visibleWorkspaces,
                  openTabs: visibleTabs,
                  activeTabPath: wsState.activeTabPath,
                  wrapLines: wsState.wrapLines,
                  fontSize: wsState.codeFontSize,
                  onClose: () => setState(() => _slideOverOpen = false),
                  onSelectTab: wsNotifier.selectTab,
                  onCloseTab: wsNotifier.closeTab,
                  onToggleWrapLines: wsNotifier.toggleWrapLines,
                  onChangeFontSize: wsNotifier.changeFontSize,
                  onCopyCode: (code, name) {
                    unawaited(MacOsActions.copyToClipboard(code));
                    toastNotifier.push(
                      'Copied $name to clipboard',
                      WafaToastTone.success,
                    );
                  },
                  onOpenInVsCode: (ws, path) =>
                      unawaited(_handleOpenInVsCode(ws, path)),
                ),
                CommandPaletteDialog(
                  open: _commandPaletteOpen,
                  sessions: visibleSessions,
                  workspaces: visibleWorkspaces,
                  actions: _paletteActions,
                  onClose: () => setState(() => _commandPaletteOpen = false),
                  onExecute: _executePaletteResult,
                ),
                StateSwitcherPopover(
                  open: _stateSwitcherOpen,
                  activePreset: activePreset,
                  onSelectPreset: _selectStatePreset,
                  onClose: () => setState(() => _stateSwitcherOpen = false),
                ),
                SettingsModal(
                  open: _settingsOpen,
                  modelContext: modelContext,
                  themeMode: ref.watch(themeControllerProvider),
                  onChangeThemeMode: (mode) {
                    ref.read(themeControllerProvider.notifier).setMode(mode);
                    final label =
                        '${mode.name[0].toUpperCase()}${mode.name.substring(1)}';
                    toastNotifier.push('Theme set to $label');
                  },
                  onClose: () => setState(() => _settingsOpen = false),
                  onSave: (next) {
                    ref.read(modelContextProvider.notifier).update(next);
                    toastNotifier.push(
                      'Saved endpoint: ${next.endpoint}',
                      WafaToastTone.success,
                    );
                  },
                ),
                WafaToastStack(
                  toasts: toasts,
                  onDismiss: toastNotifier.dismiss,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
