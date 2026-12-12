import 'command_palette_dialog.dart';

/// Static command-palette action catalogue (Command pattern metadata).
const List<PaletteActionItem> kShellPaletteActions = [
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
  PaletteActionItem(id: 'open-settings', label: 'Open Settings & Shortcuts'),
  PaletteActionItem(
    id: 'toggle-theme',
    label: 'Toggle Light / Dark Theme',
    shortcut: 'Cmd+Shift+L',
    description: 'Switch between Dark and Light studio themes',
  ),
  PaletteActionItem(
    id: 'auto-plan',
    label: 'Auto-Plan Project',
    shortcut: '/plan',
    description: 'Decompose a goal into an autonomous multi-wave plan',
  ),
  PaletteActionItem(
    id: 'open-orchestrator',
    label: 'Wave & Handoff Inspector',
    description: 'Inspect execution-plan waves, tasks, and handoffs',
  ),
];

/// Coordinates execution of a [CommandPaletteResult] by delegating to injected
/// callbacks (Command/Coordinator pattern). Keeps the shell free of a palette
/// switch and lets new actions be registered by adding to [actionHandlers].
class ShellPaletteCoordinator {
  ShellPaletteCoordinator({
    required this.onSelectSession,
    required this.onSelectWorkspace,
    required this.onOpenFile,
    required this.actionHandlers,
  });

  final void Function(String sessionId) onSelectSession;
  final void Function(String workspaceId) onSelectWorkspace;
  final void Function(String workspaceId, String filePath) onOpenFile;
  final Map<String, void Function()> actionHandlers;

  void execute(CommandPaletteResult result) {
    switch (result.category) {
      case PaletteCategory.sessions:
        final id = result.sessionId;
        if (id != null) onSelectSession(id);
      case PaletteCategory.workspaces:
        final id = result.workspaceId;
        if (id != null) onSelectWorkspace(id);
      case PaletteCategory.files:
        final workspaceId = result.workspaceId;
        final filePath = result.filePath;
        if (workspaceId != null && filePath != null) {
          onOpenFile(workspaceId, filePath);
        }
      case PaletteCategory.actions:
        final actionId = result.actionId;
        if (actionId != null) actionHandlers[actionId]?.call();
    }
  }
}
