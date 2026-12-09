import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:multi_split_view/multi_split_view.dart';

import '../../../core/constants/layout_limits.dart';
import '../../../core/constants/wafa_shortcuts.dart';
import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../application/layout_controller.dart';
import '../domain/shell_models.dart';
import 'title_bar.dart';

/// Main three-pane macOS desktop workspace shell with keyboard shortcuts,
/// persisted pane sizes, and non-blocking toast overlay.
class WafaShellScreen extends ConsumerStatefulWidget {
  const WafaShellScreen({super.key});

  @override
  ConsumerState<WafaShellScreen> createState() => _WafaShellScreenState();
}

class _WafaShellScreenState extends ConsumerState<WafaShellScreen> {
  late final MultiSplitViewController _splitController;
  String _sessionTitle = 'Wafa Architect macOS Material 3 Shell';
  bool _engineConnected = true;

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
    super.dispose();
  }

  List<Area> _buildAreas(PersistedLayout layout, double availableWidth) {
    // Guard minimum sizes if running inside a narrow test or viewport surface.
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

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final layout = ref.watch(layoutControllerProvider);
    final modelContext = ref.watch(modelContextProvider);
    final toasts = ref.watch(toastControllerProvider);
    final layoutNotifier = ref.read(layoutControllerProvider.notifier);
    final toastNotifier = ref.read(toastControllerProvider.notifier);

    return Shortcuts(
      shortcuts: buildWafaShortcuts(),
      child: Actions(
        actions: {
          NewSessionIntent: CallbackAction<NewSessionIntent>(
            onInvoke: (_) {
              setState(() => _sessionTitle = 'Untitled Architecture Session');
              toastNotifier.push('Started a new session');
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
              layoutNotifier.toggleExplorer();
              return null;
            },
          ),
          FocusSearchIntent: CallbackAction<FocusSearchIntent>(
            onInvoke: (_) {
              layoutNotifier.setSidebarOpen(true);
              return null;
            },
          ),
          ApproveBlueprintIntent: CallbackAction<ApproveBlueprintIntent>(
            onInvoke: (_) => null,
          ),
          StopGenerationIntent: CallbackAction<StopGenerationIntent>(
            onInvoke: (_) => null,
          ),
          CopyActiveFileIntent: CallbackAction<CopyActiveFileIntent>(
            onInvoke: (_) => null,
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
                      sessionTitle: _sessionTitle,
                      onRenameSession: (next) =>
                          setState(() => _sessionTitle = next),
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
                      onToggleExplorer: layoutNotifier.toggleExplorer,
                      onNewSession: () {
                        setState(
                          () => _sessionTitle = 'Untitled Architecture Session',
                        );
                        toastNotifier.push('Started a new session');
                      },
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
                                  'sidebar' => const _PanePlaceholder(
                                      key: Key('pane-sidebar'),
                                      title: 'Sessions Sidebar',
                                      subtitle: 'Phase 4',
                                      icon: LucideIcons.messageSquare,
                                      isSurface: true,
                                    ),
                                  'explorer' => const _PanePlaceholder(
                                      key: Key('pane-explorer'),
                                      title: 'Workspace & Code Inspector',
                                      subtitle: 'Phase 6',
                                      icon: LucideIcons.folderTree,
                                      isSurface: true,
                                    ),
                                  _ => const _PanePlaceholder(
                                      key: Key('pane-canvas'),
                                      title: 'Conversational Canvas',
                                      subtitle: 'Phase 5',
                                      icon: LucideIcons.sparkles,
                                      isSurface: false,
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

class _PanePlaceholder extends StatelessWidget {
  const _PanePlaceholder({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isSurface,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool isSurface;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    return ColoredBox(
      color: isSurface ? colors.bgSurface : colors.bgBase,
      child: WafaEmptyState(
        compact: true,
        icon: icon,
        title: title,
        description: subtitle,
      ),
    );
  }
}
