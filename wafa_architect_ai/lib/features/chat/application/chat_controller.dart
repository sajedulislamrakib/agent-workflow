import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/wafa_toast.dart';
import '../../engine/domain/tool_activity.dart';
import '../../sessions/application/sessions_controller.dart';
import '../../sessions/data/mock_session_repository.dart';
import '../../shell/application/layout_controller.dart';
import '../../workspace/application/workspace_controller.dart';
import '../domain/chat_models.dart';

@immutable
class ChatStreamState {
  const ChatStreamState({
    this.isStreaming = false,
    this.activeStreamingSessionId,
    this.activeStreamingMessageId,
  });

  final bool isStreaming;
  final String? activeStreamingSessionId;
  final String? activeStreamingMessageId;

  ChatStreamState copyWith({
    bool? isStreaming,
    String? activeStreamingSessionId,
    String? activeStreamingMessageId,
  }) {
    return ChatStreamState(
      isStreaming: isStreaming ?? this.isStreaming,
      activeStreamingSessionId:
          activeStreamingSessionId ?? this.activeStreamingSessionId,
      activeStreamingMessageId:
          activeStreamingMessageId ?? this.activeStreamingMessageId,
    );
  }
}

final chatControllerProvider =
    NotifierProvider<ChatController, ChatStreamState>(ChatController.new);

class ChatController extends Notifier<ChatStreamState> {
  final List<Timer> _timers = [];

  @override
  ChatStreamState build() {
    ref.onDispose(_cancelTimers);
    return const ChatStreamState();
  }

  void _cancelTimers() {
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
  }

  void _schedule(Duration delay, void Function() callback) {
    late final Timer timer;
    timer = Timer(delay, () {
      _timers.remove(timer);
      callback();
    });
    _timers.add(timer);
  }

  void sendPrompt(
    String prompt,
    List<String> attachedContext, {
    String activeWorkspaceId = 'ws-wafa-architect',
  }) {
    _cancelTimers();

    final sessionsNotifier = ref.read(sessionsControllerProvider.notifier);
    final sessionsState = ref.read(sessionsControllerProvider);
    var targetSessionId = sessionsState.activeSession?.id;

    if (targetSessionId == null) {
      final derived = prompt.length > 42
          ? '${prompt.substring(0, 42).trim()}...'
          : prompt;
      targetSessionId = sessionsNotifier.createNewSession(
        workspaceId: activeWorkspaceId,
        title: derived,
      );
    }

    final nowMs = DateTime.now().microsecondsSinceEpoch;
    final userMsgId = 'u-$nowMs';
    final assistantMsgId = 'a-${nowMs + 1}';
    final wantsBlueprint =
        RegExp(r'blueprint|scaffold|phase|app', caseSensitive: false)
            .hasMatch(prompt);

    final userMessage = ChatMessage(
      id: userMsgId,
      role: ChatRole.user,
      content: prompt,
      timestamp: 'Just now',
      attachedContext: attachedContext,
    );

    final initialAssistant = ChatMessage(
      id: assistantMsgId,
      role: ChatRole.assistant,
      content: '',
      timestamp: 'Just now',
      isStreaming: true,
      activitiesExpandedDefault: true,
      activities: [
        ToolActivity(
          id: '$assistantMsgId-t1',
          kind: ToolKind.rag,
          label: 'Searching Personal Codebase (Flutter)',
          status: ToolStatus.running,
        ),
        ToolActivity(
          id: '$assistantMsgId-t2',
          kind: ToolKind.read,
          label: 'Reading lib/core/theme/wafa_theme.dart',
          status: ToolStatus.queued,
          filePath: 'lib/core/theme/wafa_theme.dart',
          workspaceId: activeWorkspaceId,
        ),
        ToolActivity(
          id: '$assistantMsgId-t3',
          kind: ToolKind.write,
          label: 'Writing lib/features/shell/presentation/workspace_note.dart',
          status: ToolStatus.queued,
          filePath: 'lib/features/shell/presentation/workspace_note.dart',
          workspaceId: activeWorkspaceId,
        ),
      ],
    );

    final derivedTitle = prompt.length > 44 ? prompt.substring(0, 44) : prompt;
    sessionsNotifier.appendMessages(
      targetSessionId,
      [userMessage, initialAssistant],
      deriveTitleFromPrompt: derivedTitle,
    );

    state = ChatStreamState(
      isStreaming: true,
      activeStreamingSessionId: targetSessionId,
      activeStreamingMessageId: assistantMsgId,
    );

    _schedule(const Duration(milliseconds: 420), () {
      sessionsNotifier.updateMessage(
        targetSessionId!,
        assistantMsgId,
        (m) => m.copyWith(
          activities: [
            m.activities[0].copyWith(
              status: ToolStatus.done,
              durationLabel: '0.8s',
            ),
            m.activities[1].copyWith(status: ToolStatus.running),
            m.activities[2],
          ],
        ),
      );
    });

    _schedule(const Duration(milliseconds: 880), () {
      sessionsNotifier.updateMessage(
        targetSessionId!,
        assistantMsgId,
        (m) => m.copyWith(
          activities: [
            m.activities[0],
            m.activities[1].copyWith(
              status: ToolStatus.done,
              durationLabel: '0.4s',
            ),
            m.activities[2].copyWith(status: ToolStatus.running),
          ],
        ),
      );
    });

    final reply = wantsBlueprint
        ? '''
I inspected `wafa_architect_ai` and prepared a 4-phase implementation plan aligned with your `WafaColors` and `WafaMetrics` tokens.

- **Zero hardcoded values**: every component resolves colors and typography from `BuildContext`.
- **Keyboard-first**: all navigation and blueprint actions map cleanly to macOS `SingleActivator` shortcuts.

Review the blueprint below and press **Cmd+Enter** when you are ready for me to scaffold the files.'''
        : '''
I reviewed your workspace context and verified `lib/core/theme/wafa_theme.dart` against your Material 3 macOS guidelines.

### Findings & Generated Artifact

- **Theme isolation**: `WafaColors`, `WafaMetrics`, and `WafaTypography` cleanly separate visual tokens from widget build logic.
- **SSE readiness**: `AgentEvent` sealed subclasses cover `thinking`, `toolStart`, `toolEnd`, `token`, `blueprint`, `fileWritten`, and `error`.

```dart:lib/features/shell/presentation/workspace_note.dart
@immutable
class WorkspaceArchitectureNote {
  const WorkspaceArchitectureNote({
    required this.title,
    required this.verifiedAt,
    required this.checklist,
  });
}
```''';

    _schedule(const Duration(milliseconds: 1300), () {
      ref.read(workspaceControllerProvider.notifier).markFileWritten(
            activeWorkspaceId,
            'lib/features/shell/presentation/workspace_note.dart',
            '''import 'package:flutter/foundation.dart';

@immutable
class WorkspaceArchitectureNote {
  const WorkspaceArchitectureNote({
    required this.title,
    required this.verifiedAt,
    required this.checklist,
  });

  final String title;
  final DateTime verifiedAt;
  final List<String> checklist;
}
''',
            'dart',
          );
      sessionsNotifier.updateMessage(
        targetSessionId!,
        assistantMsgId,
        (m) => m.copyWith(
          activitySummary: 'Used 3 tools in 1.9s',
          activities: [
            m.activities[0],
            m.activities[1],
            m.activities[2].copyWith(
              status: ToolStatus.done,
              durationLabel: '0.7s',
            ),
          ],
        ),
      );

      final chunks = <String>[];
      for (var i = 0; i < reply.length; i += 24) {
        final end = (i + 24 > reply.length) ? reply.length : i + 24;
        chunks.add(reply.substring(i, end));
      }

      var acc = '';
      for (var idx = 0; idx < chunks.length; idx++) {
        final isLast = idx == chunks.length - 1;
        final chunk = chunks[idx];
        _schedule(Duration(milliseconds: 24 * (idx + 1)), () {
          acc += chunk;
          sessionsNotifier.updateMessage(
            targetSessionId!,
            assistantMsgId,
            (m) => m.copyWith(
              content: acc,
              isStreaming: !isLast,
              blueprint: (isLast && wantsBlueprint)
                  ? kInitialBlueprint.copyWith(
                      id: 'bp-${DateTime.now().millisecondsSinceEpoch}',
                      status: BlueprintStatus.awaitingApproval,
                    )
                  : m.blueprint,
            ),
          );
          if (isLast) {
            state = const ChatStreamState(isStreaming: false);
          }
        });
      }
    });
  }

  void stopGeneration() {
    _cancelTimers();
    final sessionId = state.activeStreamingSessionId;
    final messageId = state.activeStreamingMessageId;
    if (sessionId != null && messageId != null) {
      ref.read(sessionsControllerProvider.notifier).updateMessage(
            sessionId,
            messageId,
            (m) => m.copyWith(
              isStreaming: false,
              content: m.content.isNotEmpty
                  ? '${m.content}\n\n*(Generation stopped by user)*'
                  : '*(Generation stopped by user)*',
              activities: [
                for (final a in m.activities)
                  if (a.status == ToolStatus.running ||
                      a.status == ToolStatus.queued)
                    a.copyWith(status: ToolStatus.done, durationLabel: 'stopped')
                  else
                    a,
              ],
            ),
          );
    }
    state = const ChatStreamState(isStreaming: false);
    ref
        .read(toastControllerProvider.notifier)
        .push('Stopped generation', WafaToastTone.warning);
  }

  void approveBlueprint(String blueprintId) {
    final sessionsNotifier = ref.read(sessionsControllerProvider.notifier);
    final toastNotifier = ref.read(toastControllerProvider.notifier);

    sessionsNotifier.updateBlueprint(
      blueprintId,
      (bp) => bp.copyWith(
        status: BlueprintStatus.building,
        phases: [
          for (final p in bp.phases)
            if (p.number == 3) p.copyWith(status: PhaseStatus.running) else p,
        ],
      ),
    );
    toastNotifier.push('Blueprint approved — building Phase 3 & Phase 4...');

    _schedule(const Duration(milliseconds: 1100), () {
      sessionsNotifier.updateBlueprint(
        blueprintId,
        (bp) => bp.copyWith(
          phases: [
            for (final p in bp.phases)
              if (p.number == 3)
                p.copyWith(
                  status: PhaseStatus.done,
                  items: [for (final it in p.items) it.copyWith(done: true)],
                )
              else if (p.number == 4)
                p.copyWith(status: PhaseStatus.running)
              else
                p,
          ],
        ),
      );
    });

    _schedule(const Duration(milliseconds: 2200), () {
      sessionsNotifier.updateBlueprint(
        blueprintId,
        (bp) => bp.copyWith(
          status: BlueprintStatus.done,
          phases: [
            for (final p in bp.phases)
              p.copyWith(
                status: PhaseStatus.done,
                items: [for (final it in p.items) it.copyWith(done: true)],
              ),
          ],
        ),
      );
      toastNotifier.push(
        'All 4 Blueprint phases built cleanly',
        WafaToastTone.success,
      );
    });
  }

  void requestRevision(String blueprintId, String feedback) {
    ref.read(sessionsControllerProvider.notifier).updateBlueprint(
          blueprintId,
          (bp) => bp.copyWith(
            status: BlueprintStatus.draft,
            revisionNote: feedback,
          ),
        );
    ref
        .read(toastControllerProvider.notifier)
        .push('Revision note attached to Blueprint', WafaToastTone.warning);
  }

  void copyPlan(BlueprintData blueprint) {
    final buffer = StringBuffer()
      ..writeln('# ${blueprint.projectName}')
      ..writeln(blueprint.summary)
      ..writeln();
    for (final p in blueprint.phases) {
      buffer.writeln('## Phase ${p.number}: ${p.title} (${p.fileCount} files)');
      for (final item in p.items) {
        buffer.writeln('- [${item.done ? 'x' : ' '}] ${item.label}');
      }
      buffer.writeln();
    }
    Clipboard.setData(ClipboardData(text: buffer.toString()));
    ref
        .read(toastControllerProvider.notifier)
        .push('Blueprint markdown copied to clipboard', WafaToastTone.success);
  }

  void setStreamingOverride(bool streaming) {
    state = state.copyWith(isStreaming: streaming);
  }
}
