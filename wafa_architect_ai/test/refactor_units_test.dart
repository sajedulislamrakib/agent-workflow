import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:wafa_architect_ai/core/constants/layout_limits.dart';
import 'package:wafa_architect_ai/core/network/api_endpoints.dart';
import 'package:wafa_architect_ai/core/utils/posix_path.dart';
import 'package:wafa_architect_ai/core/widgets/tool_visuals.dart';
import 'package:wafa_architect_ai/features/chat/application/agent_event_handlers.dart';
import 'package:wafa_architect_ai/features/engine/domain/tool_activity.dart';
import 'package:wafa_architect_ai/features/shell/domain/shell_models.dart';
import 'package:wafa_architect_ai/features/shell/presentation/command_palette_dialog.dart';
import 'package:wafa_architect_ai/features/shell/presentation/shell_palette_actions.dart';
import 'package:wafa_architect_ai/features/shell/presentation/shell_split_areas.dart';

void main() {
  group('ToolVisuals registry', () {
    test('registered tool ids map to dedicated icons', () {
      const worktree = ToolActivity(
        id: ApiEndpoints.toolManageGitWorktree,
        kind: ToolKind.shell,
        label: 'worktree',
        status: ToolStatus.running,
      );
      expect(ToolVisuals.iconFor(worktree), LucideIcons.gitFork);
      expect(ToolVisuals.registered, isNotEmpty);
    });

    test('unknown tools fall back to the kind icon', () {
      const read = ToolActivity(
        id: 'unknown_tool',
        kind: ToolKind.read,
        label: 'read',
        status: ToolStatus.done,
      );
      expect(ToolVisuals.iconFor(read), LucideIcons.fileCode2);
    });
  });

  test('upsertAgentLane adds then updates a lane in place', () {
    final lanes = upsertAgentLane(const [], 'architect', 'designing');
    expect(lanes.single.role, 'architect');
    expect(lanes.single.active, isTrue);

    final updated = upsertAgentLane(lanes, 'ARCHITECT', 'done', active: false);
    expect(updated, hasLength(1));
    expect(updated.single.role, 'architect');
    expect(updated.single.status, 'done');
    expect(updated.single.active, isFalse);
  });

  test('buildShellAreas honors open flags and compact clamps', () {
    final wide = buildShellAreas(
      const PersistedLayout(),
      LayoutLimits.minWindowWidth + 200,
    );
    expect(wide.map((a) => a.id).toList(), ['sidebar', 'canvas', 'explorer']);

    final hidden = buildShellAreas(
      const PersistedLayout(leftOpen: false, rightOpen: false),
      LayoutLimits.minWindowWidth,
    );
    expect(hidden.map((a) => a.id).toList(), ['canvas']);

    final compact = buildShellAreas(
      const PersistedLayout(),
      800,
    );
    final sidebar = compact.firstWhere((a) => a.id == 'sidebar');
    expect(sidebar.min, 140);
  });

  test('isSafeRelativePath rejects absolute and parent escapes', () {
    expect(isSafeRelativePath('lib/main.dart'), isTrue);
    expect(isSafeRelativePath('/etc/passwd'), isFalse);
    expect(isSafeRelativePath('../secret'), isFalse);
    expect(isSafeRelativePath(''), isFalse);
  });

  test('ShellPaletteCoordinator routes to injected callbacks', () {
    String? session;
    String? ws;
    String? file;
    String? action;

    final coordinator = ShellPaletteCoordinator(
      onSelectSession: (id) => session = id,
      onSelectWorkspace: (id) => ws = id,
      onOpenFile: (workspaceId, path) => file = '$workspaceId:$path',
      actionHandlers: {'new-session': () => action = 'new-session'},
    );

    coordinator.execute(
      const CommandPaletteResult(
        category: PaletteCategory.sessions,
        id: 's1',
        title: 'S1',
        sessionId: 'sess-1',
      ),
    );
    coordinator.execute(
      const CommandPaletteResult(
        category: PaletteCategory.workspaces,
        id: 'w1',
        title: 'W1',
        workspaceId: 'ws-1',
      ),
    );
    coordinator.execute(
      const CommandPaletteResult(
        category: PaletteCategory.files,
        id: 'f1',
        title: 'F1',
        workspaceId: 'ws-1',
        filePath: 'lib/a.dart',
      ),
    );
    coordinator.execute(
      const CommandPaletteResult(
        category: PaletteCategory.actions,
        id: 'a1',
        title: 'A1',
        actionId: 'new-session',
      ),
    );

    expect(session, 'sess-1');
    expect(ws, 'ws-1');
    expect(file, 'ws-1:lib/a.dart');
    expect(action, 'new-session');
  });
}