import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../chat/domain/chat_models.dart';
import '../../engine/domain/tool_activity.dart';
import '../../sessions/data/mock_session_repository.dart';

enum AppStatePreset {
  idle('Idle · Active Workspace',
      'Completed thread, collapsed timeline, interactive blueprint'),
  streaming('Streaming Response',
      'Token-by-token streaming text with Stop generation control'),
  toolRunning('Tool Running',
      'Expanded live timeline with sky-pulsing and queued badges'),
  blueprintApproval('Blueprint Awaiting Approval',
      'Amber approval banner ready for Cmd+Enter or revision'),
  building('Build In Progress',
      'Phases executing live with newly generated files highlighted'),
  toolError('Error (Tool Failed + Retry)',
      'Failed tool badge with expandable details and Retry button'),
  engineOffline('Engine Offline',
      'Red disconnected pill in title bar with Retry ghost button'),
  emptySessions('Empty Session List',
      'Clean sidebar empty state + centered 4-card New Session canvas'),
  noWorkspaces('No Workspaces Yet',
      'Explorer empty state + Inspector select-a-file empty state'),
  longCode('Long Code File',
      'Expanded Code Inspector on Dart ThemeData file'),
  loadingSkeletons('Loading Skeletons',
      'Shimmer placeholders across sidebar, chat canvas, and tree');

  const AppStatePreset(this.label, this.description);
  final String label;
  final String description;
}

final statePresetProvider =
    NotifierProvider<StatePresetController, AppStatePreset>(
        StatePresetController.new);

class StatePresetController extends Notifier<AppStatePreset> {
  @override
  AppStatePreset build() => AppStatePreset.idle;

  void select(AppStatePreset preset) {
    state = preset;
  }
}

/// Builds deterministic preview messages for state presets that override the active thread.
List<ChatMessage>? buildPresetMessages(AppStatePreset preset) {
  if (preset == AppStatePreset.toolRunning) {
    return const [
      ChatMessage(
        id: 'pr-u1',
        role: ChatRole.user,
        content:
            'Inspect my Flutter theme tokens and scaffold the responsive Command Palette modal with keyboard traversal.',
        timestamp: 'Just now',
      ),
      ChatMessage(
        id: 'pr-a1',
        role: ChatRole.assistant,
        timestamp: 'Just now',
        isStreaming: true,
        activitiesExpandedDefault: true,
        activities: [
          ToolActivity(
            id: 'tr1',
            kind: ToolKind.rag,
            label: 'Searching Personal Codebase (Flutter)',
            status: ToolStatus.done,
            durationLabel: '1.4s',
          ),
          ToolActivity(
            id: 'tr2',
            kind: ToolKind.web,
            label: 'Searching pub.dev (flutter_animate 4.5)',
            status: ToolStatus.done,
            durationLabel: '2.1s',
          ),
          ToolActivity(
            id: 'tr3',
            kind: ToolKind.read,
            label: 'Reading lib/core/theme/wafa_theme.dart',
            status: ToolStatus.done,
            durationLabel: '0.3s',
            filePath: 'lib/core/theme/wafa_theme.dart',
            workspaceId: 'ws-wafa-architect',
          ),
          ToolActivity(
            id: 'tr4',
            kind: ToolKind.write,
            label: 'Writing lib/shared/widgets/wafa_controls.dart',
            status: ToolStatus.running,
            filePath: 'lib/core/theme/wafa_colors.dart',
            workspaceId: 'ws-wafa-architect',
          ),
          ToolActivity(
            id: 'tr5',
            kind: ToolKind.write,
            label: 'Writing lib/features/shell/presentation/wafa_shell_screen.dart',
            status: ToolStatus.queued,
            filePath: 'lib/main.dart',
            workspaceId: 'ws-wafa-architect',
          ),
        ],
        content:
            'Synthesizing keyboard intent bindings (`Cmd+K`, `ArrowUp/Down`, `Enter`) and matching the 560px centered modal geometry to `WafaMetrics.overlayShadow`...',
      ),
    ];
  }

  if (preset == AppStatePreset.toolError) {
    return const [
      ChatMessage(
        id: 'err-u1',
        role: ChatRole.user,
        content:
            'Search Tavily for the latest window_manager breaking changes in Flutter and update our title bar.',
        timestamp: '12:22 PM',
      ),
      ChatMessage(
        id: 'err-a1',
        role: ChatRole.assistant,
        timestamp: '12:22 PM',
        activitiesExpandedDefault: true,
        activities: [
          ToolActivity(
            id: 'te1',
            kind: ToolKind.read,
            label: 'Reading lib/main.dart',
            status: ToolStatus.done,
            durationLabel: '0.3s',
            filePath: 'lib/main.dart',
            workspaceId: 'ws-wafa-architect',
          ),
          ToolActivity(
            id: 'te2',
            kind: ToolKind.web,
            label: 'Searching pub.dev via Tavily',
            status: ToolStatus.failed,
            durationLabel: '4.8s',
            errorDetails:
                'Upstream Tavily proxy returned HTTP 504 Gateway Timeout after 4800ms (endpoint: localhost:3333/tools/tavily). Local codebase RAG remains healthy.',
          ),
        ],
        content:
            'The web lookup timed out while querying `pub.dev` through the local Tavily bridge. You can retry the tool call below or proceed using your cached local codebase index.',
      ),
    ];
  }

  if (preset == AppStatePreset.building) {
    final buildingBlueprint = kInitialBlueprint.copyWith(
      status: BlueprintStatus.building,
      phases: [
        for (final p in kInitialBlueprint.phases)
          if (p.number <= 2)
            p.copyWith(
              status: PhaseStatus.done,
              items: [for (final it in p.items) it.copyWith(done: true)],
            )
          else if (p.number == 3)
            p.copyWith(
              status: PhaseStatus.running,
              items: [
                for (var i = 0; i < p.items.length; i++)
                  p.items[i].copyWith(done: i == 0),
              ],
            )
          else
            p.copyWith(status: PhaseStatus.pending),
      ],
    );

    return [
      const ChatMessage(
        id: 'bld-u1',
        role: ChatRole.user,
        content:
            'Approved. Build out Phase 3 and wire the AgentEvent stream into our workspace state.',
        timestamp: '12:24 PM',
      ),
      ChatMessage(
        id: 'bld-a1',
        role: ChatRole.assistant,
        timestamp: '12:24 PM',
        isStreaming: true,
        activitiesExpandedDefault: true,
        activities: const [
          ToolActivity(
            id: 'tb1',
            kind: ToolKind.write,
            label: 'Writing lib/features/engine/domain/agent_event.dart',
            status: ToolStatus.done,
            durationLabel: '1.9s',
            filePath: 'lib/features/engine/domain/agent_event.dart',
            workspaceId: 'ws-wafa-architect',
          ),
          ToolActivity(
            id: 'tb2',
            kind: ToolKind.write,
            label: 'Writing lib/core/theme/wafa_theme.dart',
            status: ToolStatus.running,
            filePath: 'lib/core/theme/wafa_theme.dart',
            workspaceId: 'ws-wafa-architect',
          ),
        ],
        content:
            'Blueprint approved. Phase 1 and Phase 2 verified clean; currently generating Phase 3 SSE stream handlers and updating `wafa_theme.dart`.',
        blueprint: buildingBlueprint,
      ),
    ];
  }

  return null;
}

@immutable
class PaletteActionItem {
  const PaletteActionItem({
    required this.id,
    required this.label,
    this.shortcut,
    this.description,
  });

  final String id;
  final String label;
  final String? shortcut;
  final String? description;
}
