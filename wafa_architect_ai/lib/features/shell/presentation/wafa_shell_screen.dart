import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:multi_split_view/multi_split_view.dart';

import '../../../core/constants/layout_limits.dart';
import '../../../core/constants/wafa_shortcuts.dart';
import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../chat/application/chat_controller.dart';
import '../../engine/application/engine_controller.dart';
import '../domain/shell_models.dart';
import '../../orchestrator/presentation/auto_plan_dialog.dart';
import '../../orchestrator/presentation/orchestrator_inspector_dialog.dart';
import '../../sessions/application/sessions_controller.dart';
import '../../workspace/application/workspace_controller.dart';
import '../application/layout_controller.dart';
import '../application/theme_controller.dart';
import 'command_palette_dialog.dart';
import 'settings_screen.dart';
import 'shell_canvas_pane.dart';
import 'shell_panes.dart';
import 'shell_palette_actions.dart';
import 'shell_project_actions.dart';
import 'shell_split_areas.dart';
import 'shell_title_pane.dart';

/// Main three-pane macOS desktop workspace shell with keyboard shortcuts,
/// persisted pane sizes, Cmd+K Command Palette, slide-over inspector, and
/// non-blocking toast overlay. All data comes from the live engine at
/// `http://localhost:3333`; empty/offline states are genuine.
///
/// The shell itself watches only [layoutControllerProvider] (pane
/// visibility). Title bar, sidebar, canvas, explorer, header, slide-over,
/// and palette are consumer panes (`shell_title_pane.dart`,
/// `shell_panes.dart`, `shell_canvas_pane.dart`) with narrow watches, so
/// SSE token flushes rebuild only the canvas subtree.
class WafaShellScreen extends ConsumerStatefulWidget {
  const WafaShellScreen({super.key, this.portfolioCategory});

  /// When set (coding portals), the left rail gains a Projects tab that
  /// surfaces portfolio projects in this category. Null = chat only.
  final String? portfolioCategory;

  @override
  ConsumerState<WafaShellScreen> createState() => _WafaShellScreenState();
}

class _WafaShellScreenState extends ConsumerState<WafaShellScreen> {
  late final MultiSplitViewController _splitController;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  late final ShellProjectActions _projectActions;
  bool _slideOverOpen = false;
  bool _commandPaletteOpen = false;
  bool _settingsOpen = false;

  @override
  void initState() {
    super.initState();
    final initial = ref.read(layoutControllerProvider);
    _splitController = MultiSplitViewController(
      areas: buildShellAreas(initial, LayoutLimits.minWindowWidth),
    );
    _projectActions = ShellProjectActions(
      ref: ref,
      onOpenSlideOver: () {
        if (mounted) setState(() => _slideOverOpen = true);
      },
    );
  }

  @override
  void dispose() {
    _splitController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _syncAreas(PersistedLayout layout, double availableWidth) {
    final desiredIds = [
      if (layout.leftOpen) 'sidebar',
      'canvas',
      if (layout.rightOpen) 'explorer',
    ];
    final currentIds = _splitController.areas
        .map((a) => a.id as String)
        .toList();
    if (desiredIds.join(',') != currentIds.join(',')) {
      _splitController.areas = buildShellAreas(layout, availableWidth);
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
    final newId = ref
        .read(sessionsControllerProvider.notifier)
        .createNewSession(workspaceId: wsId);
    unawaited(ref.read(agentRepositoryProvider).resetSession(sessionId: newId));
    ref.read(toastControllerProvider.notifier).push('Started a new session');
  }

  void _executePaletteResult(CommandPaletteResult result) {
    final layoutNotifier = ref.read(layoutControllerProvider.notifier);
    ShellPaletteCoordinator(
      onSelectSession: (id) {
        ref.read(sessionsControllerProvider.notifier).selectSession(id);
      },
      onSelectWorkspace: (id) {
        ref.read(workspaceControllerProvider.notifier).selectWorkspace(id);
        layoutNotifier.setExplorerOpen(true);
      },
      onOpenFile: (workspaceId, filePath) {
        unawaited(_projectActions.openFile(workspaceId, filePath));
      },
      actionHandlers: {
        'new-session': _createNewSession,
        'toggle-sidebar': layoutNotifier.toggleSidebar,
        'toggle-explorer': layoutNotifier.toggleExplorer,
        'open-settings': () => setState(() => _settingsOpen = true),
        'toggle-theme': _toggleTheme,
        'auto-plan': () => unawaited(
          showDialog<void>(
            context: context,
            builder: (_) => const AutoPlanDialog(),
          ),
        ),
        'open-orchestrator': () =>
            unawaited(showOrchestratorInspectorDialog(context)),
      },
    ).execute(result);
  }

  void _toggleTheme() {
    final brightness = Theme.of(context).brightness;
    ref.read(themeControllerProvider.notifier).toggle(brightness);
    final nextLabel = brightness == Brightness.dark ? 'Light' : 'Dark';
    ref
        .read(toastControllerProvider.notifier)
        .push('Switched to $nextLabel theme');
  }

  Future<void> _selectProjectFolder() async {
    final picker = ref.read(directoryPickerProvider);
    final currentPath = ref.read(workspaceControllerProvider).activeProjectPath;
    final selected = await picker.pickDirectory(initialDirectory: currentPath);
    if (selected == null || selected.isEmpty || !mounted) return;
    final sessionId =
        ref.read(sessionsControllerProvider).activeSession?.id ?? '';
    await ref
        .read(workspaceControllerProvider.notifier)
        .openProjectAtPath(selected, sessionId: sessionId);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final layout = ref.watch(layoutControllerProvider);
    final layoutNotifier = ref.read(layoutControllerProvider.notifier);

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
              final notifier = ref.read(layoutControllerProvider.notifier);
              final nextOpen = !ref.read(layoutControllerProvider).rightOpen;
              if (nextOpen) setState(() => _slideOverOpen = false);
              notifier.setExplorerOpen(nextOpen);
              return null;
            },
          ),
          FocusSearchIntent: CallbackAction<FocusSearchIntent>(
            onInvoke: (_) {
              layoutNotifier.setSidebarOpen(true);
              // The sidebar pane mounts asynchronously after the layout
              // rebuild; retry across frames until its search field can
              // actually take focus (single post-frame raced the mount).
              void tryFocus() {
                if (!mounted) return;
                if (_searchFocusNode.canRequestFocus) {
                  _searchFocusNode.requestFocus();
                } else {
                  WidgetsBinding.instance.addPostFrameCallback(
                    (_) => tryFocus(),
                  );
                }
              }

              WidgetsBinding.instance.addPostFrameCallback((_) => tryFocus());
              return null;
            },
          ),
          ApproveBlueprintIntent: CallbackAction<ApproveBlueprintIntent>(
            onInvoke: (_) {
              final messages =
                  ref
                      .read(sessionsControllerProvider)
                      .activeSession
                      ?.messages ??
                  const [];
              for (final m in messages) {
                final bp = m.blueprint;
                if (bp != null && bp.status.name == 'awaitingApproval') {
                  ref
                      .read(chatControllerProvider.notifier)
                      .approveBlueprint(bp.id);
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
              } else if (_slideOverOpen) {
                setState(() => _slideOverOpen = false);
              } else if (ref.read(chatControllerProvider).isStreaming) {
                ref.read(chatControllerProvider.notifier).stopGeneration();
              } else {
                // Nothing to dismiss: blur the focused node so Esc always
                // has a visible effect (keyboard returns to the shell).
                FocusManager.instance.primaryFocus?.unfocus();
              }
              return null;
            },
          ),
          CopyActiveFileIntent: CallbackAction<CopyActiveFileIntent>(
            onInvoke: (_) {
              unawaited(_projectActions.copyActiveFileContents());
              return null;
            },
          ),
          ToggleThemeIntent: CallbackAction<ToggleThemeIntent>(
            onInvoke: (_) {
              _toggleTheme();
              return null;
            },
          ),
          ToggleSettingsIntent: CallbackAction<ToggleSettingsIntent>(
            onInvoke: (_) {
              setState(() => _settingsOpen = !_settingsOpen);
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
                    ShellTitleBarPane(
                      onNewSession: _createNewSession,
                      onOpenCommandPalette: () =>
                          setState(() => _commandPaletteOpen = true),
                      onToggleTheme: _toggleTheme,
                      onCloseSlideOver: () =>
                          setState(() => _slideOverOpen = false),
                    ),
                    ShellProjectHeaderPane(
                      projectActions: _projectActions,
                      onSelectFolder: _selectProjectFolder,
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
                                highlightedColor: colors.accentSky.withValues(
                                  alpha: 0.5,
                                ),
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
                                  'sidebar' => ShellSessionsPane(
                                    portfolioCategory: widget.portfolioCategory,
                                    searchController: _searchController,
                                    searchFocusNode: _searchFocusNode,
                                    onNewSession: _createNewSession,
                                    onOpenSettings: () =>
                                        setState(() => _settingsOpen = true),
                                  ),
                                  'explorer' => ShellExplorerPane(
                                    projectActions: _projectActions,
                                  ),
                                  _ => ShellCanvasPane(
                                    projectActions: _projectActions,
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
                ShellSlideOverPane(
                  open: _slideOverOpen,
                  onClose: () => setState(() => _slideOverOpen = false),
                  projectActions: _projectActions,
                ),
                // Settings: full-body modal panel over a scrim (Kilo-style).
                // The canvas stays mounted underneath so chat state and
                // streaming survive an Esc close.
                if (_settingsOpen)
                  SettingsScreen(
                    key: const Key('settings-screen'),
                    onClose: () => setState(() => _settingsOpen = false),
                  ),
                ShellCommandPalettePane(
                  open: _commandPaletteOpen,
                  onClose: () => setState(() => _commandPaletteOpen = false),
                  onExecute: _executePaletteResult,
                ),
                Consumer(
                  builder: (context, ref, _) => WafaToastStack(
                    toasts: ref.watch(toastControllerProvider),
                    onDismiss: ref
                        .read(toastControllerProvider.notifier)
                        .dismiss,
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
