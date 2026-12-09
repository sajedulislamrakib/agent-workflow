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
import '../../sessions/application/sessions_controller.dart';
import '../../sessions/presentation/sessions_sidebar.dart';
import '../../workspace/application/workspace_controller.dart';
import '../../workspace/domain/workspace_models.dart';
import '../../workspace/presentation/right_panel.dart';
import '../../workspace/presentation/slide_over_inspector.dart';
import '../application/layout_controller.dart';
import '../domain/shell_models.dart';
import 'title_bar.dart';

/// Main three-pane macOS desktop workspace shell with keyboard shortcuts,
/// persisted pane sizes, slide-over inspector, and non-blocking toast overlay.
class WafaShellScreen extends ConsumerStatefulWidget {
  const WafaShellScreen({super.key});

  @override
  ConsumerState<WafaShellScreen> createState() => _WafaShellScreenState();
}

class _WafaShellScreenState extends ConsumerState<WafaShellScreen> {
  late final MultiSplitViewController _splitController;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  bool _engineConnected = true;
  bool _slideOverOpen = false;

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
    final wsId = ref.read(workspaceControllerProvider).activeWorkspaceId;
    ref
        .read(sessionsControllerProvider.notifier)
        .createNewSession(workspaceId: wsId);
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

    final activeSession = sessionsState.activeSession;
    final activeMessages = activeSession?.messages ?? const <ChatMessage>[];
    final activeWorkspace = wsState.activeWorkspace;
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
              toastNotifier.push('Command Palette (Cmd+K) ready in Phase 7');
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
                  chatNotifier.approveBlueprint(bp.id);
                  break;
                }
              }
              return null;
            },
          ),
          StopGenerationIntent: CallbackAction<StopGenerationIntent>(
            onInvoke: (_) {
              if (_slideOverOpen) {
                setState(() => _slideOverOpen = false);
              } else if (chatStreamState.isStreaming) {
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
                      engineConnected: _engineConnected,
                      onRetryEngine: () {
                        setState(() => _engineConnected = true);
                        toastNotifier.push(
                          'Reconnected to Local Engine • ${modelContext.endpoint}',
                          WafaToastTone.success,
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
                      onOpenCommandPalette: () {
                        toastNotifier.push(
                          'Command Palette (Cmd+K) ready in Phase 7',
                        );
                      },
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
                                      sessions: sessionsState.sessions,
                                      activeSessionId: activeSession?.id,
                                      searchController: _searchController,
                                      searchFocusNode: _searchFocusNode,
                                      searchQuery: sessionsState.searchQuery,
                                      onSearchChanged:
                                          sessionsNotifier.setSearchQuery,
                                      onSelectSession:
                                          sessionsNotifier.selectSession,
                                      onNewSession: _createNewSession,
                                      onTogglePin: sessionsNotifier.togglePin,
                                      onRenameSession:
                                          sessionsNotifier.renameSession,
                                      onDeleteSession: (id) {
                                        sessionsNotifier.deleteSession(id);
                                        toastNotifier.push('Session deleted');
                                      },
                                      onOpenSettings: () {
                                        toastNotifier.push(
                                          'Settings modal ready in Phase 7',
                                        );
                                      },
                                      onToggleStateSwitcher: () {
                                        toastNotifier.push(
                                          'State switcher ready in Phase 7',
                                        );
                                      },
                                    ),
                                  'explorer' => RightPanel(
                                      key: const Key('pane-explorer'),
                                      viewMode: layout.rightViewMode,
                                      splitRatio: layout.rightSplitRatio,
                                      workspaces: wsState.workspaces,
                                      activeWorkspaceId:
                                          wsState.activeWorkspaceId,
                                      expandedFolders: wsState.expandedFolders,
                                      openTabs: wsState.openTabs,
                                      activeTabPath: wsState.activeTabPath,
                                      wrapLines: wsState.wrapLines,
                                      fontSize: wsState.codeFontSize,
                                      isLoading: false,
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
                                      isLoading: false,
                                      engineConnected: _engineConnected,
                                      endpoint: modelContext.endpoint,
                                      activeWorkspaceId:
                                          activeWorkspace?.id ??
                                              'ws-wafa-architect',
                                      activeWorkspaceName:
                                          activeWorkspace?.name,
                                      attachableFilePaths: attachableFilePaths,
                                      onSendPrompt: (prompt, ctx) {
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
                                      onApproveBlueprint:
                                          chatNotifier.approveBlueprint,
                                      onRequestRevision:
                                          chatNotifier.requestRevision,
                                      onCopyPlan: chatNotifier.copyPlan,
                                      onOpenFile: (wsId, path) =>
                                          unawaited(_openFile(wsId, path)),
                                      onRetryTool: (_) {
                                        toastNotifier.push(
                                          'Tool retried',
                                          WafaToastTone.success,
                                        );
                                      },
                                      onRetryEngine: () {
                                        setState(() => _engineConnected = true);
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
                  workspaces: wsState.workspaces,
                  openTabs: wsState.openTabs,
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
