import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/wafa_toast.dart';
import '../../engine/application/engine_controller.dart';
import '../../engine/domain/agent_event.dart';
import '../../engine/domain/agent_repository.dart';
import '../../engine/domain/tool_activity.dart';
import '../../sessions/application/sessions_controller.dart';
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
  final Map<String, DateTime> _toolStartTimes = {};
  StreamSubscription<AgentEvent>? _streamSub;
  AgentCancellationToken? _cancelToken;

  @override
  ChatStreamState build() {
    ref.onDispose(_disposeActiveRun);
    return const ChatStreamState();
  }

  void _disposeActiveRun() {
    _cancelToken?.cancel();
    _cancelToken = null;
    unawaited(_streamSub?.cancel());
    _streamSub = null;
    _toolStartTimes.clear();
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
    _disposeActiveRun();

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
    );

    final derivedTitle = prompt.length > 44 ? prompt.substring(0, 44) : prompt;
    sessionsNotifier.appendMessages(
      targetSessionId,
      [userMessage, initialAssistant],
      deriveTitleFromPrompt: derivedTitle,
    );

    final token = AgentCancellationToken();
    _cancelToken = token;
    state = ChatStreamState(
      isStreaming: true,
      activeStreamingSessionId: targetSessionId,
      activeStreamingMessageId: assistantMsgId,
    );

    final modelContext = ref.read(modelContextProvider);
    final repo = ref.read(agentRepositoryProvider);
    final stream = repo.sendPrompt(
      sessionId: targetSessionId,
      prompt: prompt,
      attachedContext: attachedContext,
      workspaceId: activeWorkspaceId,
      model: modelContext.model,
      stack: modelContext.stack,
      cancelToken: token,
    );

    _streamSub = stream.listen(
      (event) => _handleAgentEvent(
        targetSessionId!,
        assistantMsgId,
        event,
      ),
      onError: (Object error) {
        _finishStreaming(targetSessionId!, assistantMsgId);
        ref
            .read(toastControllerProvider.notifier)
            .push('Stream failed: $error', WafaToastTone.error);
      },
      onDone: () {
        _finishStreaming(targetSessionId!, assistantMsgId);
        unawaited(ref.read(workspaceControllerProvider.notifier).refresh());
      },
      cancelOnError: false,
    );
  }

  void _handleAgentEvent(
    String sessionId,
    String messageId,
    AgentEvent event,
  ) {
    final sessionsNotifier = ref.read(sessionsControllerProvider.notifier);

    switch (event) {
      case AgentThinkingEvent(:final message):
        sessionsNotifier.updateMessage(
          sessionId,
          messageId,
          (m) => m.activities.isEmpty
              ? m.copyWith(activitySummary: message)
              : m,
        );

      case AgentToolStartEvent(:final tool):
        _toolStartTimes[tool.id] = DateTime.now();
        sessionsNotifier.updateMessage(sessionId, messageId, (m) {
          final idx = m.activities.indexWhere((a) => a.id == tool.id);
          final nextActivities = idx >= 0
              ? [
                  for (var i = 0; i < m.activities.length; i++)
                    if (i == idx) tool else m.activities[i],
                ]
              : [...m.activities, tool];
          return m.copyWith(activities: nextActivities);
        });

      case AgentToolEndEvent(
          :final toolId,
          :final status,
          :final durationLabel,
          :final errorDetails,
        ):
        final startedAt = _toolStartTimes.remove(toolId);
        final resolvedDuration = durationLabel.isNotEmpty
            ? durationLabel
            : startedAt != null
                ? '${(DateTime.now().difference(startedAt).inMilliseconds / 1000.0).toStringAsFixed(1)}s'
                : '';
        sessionsNotifier.updateMessage(sessionId, messageId, (m) {
          final nextActivities = [
            for (final a in m.activities)
              if (a.id == toolId)
                a.copyWith(
                  status: status,
                  durationLabel: resolvedDuration,
                  errorDetails: errorDetails,
                )
              else
                a,
          ];
          final allFinished = nextActivities.every(
            (a) => a.status == ToolStatus.done || a.status == ToolStatus.failed,
          );
          final summary = allFinished
              ? 'Used ${nextActivities.length} tools'
              : m.activitySummary;
          return m.copyWith(
            activities: nextActivities,
            activitySummary: summary,
          );
        });

      case AgentTokenEvent(:final delta):
        sessionsNotifier.updateMessage(
          sessionId,
          messageId,
          (m) => m.copyWith(content: '${m.content}$delta'),
        );

      case AgentBlueprintEvent(:final blueprint):
        sessionsNotifier.updateMessage(
          sessionId,
          messageId,
          (m) => m.copyWith(blueprint: blueprint),
        );

      case AgentFileWrittenEvent(
          :final workspaceId,
          :final path,
          :final content,
          :final language,
        ):
        if (!_isSafeRelativePath(path)) return;
        ref.read(workspaceControllerProvider.notifier).markFileWritten(
              workspaceId,
              path,
              content,
              language,
            );

      case AgentErrorEvent(:final message):
        sessionsNotifier.updateMessage(
          sessionId,
          messageId,
          (m) => m.copyWith(
            isStreaming: false,
            content: m.content.isEmpty
                ? '*(Engine error: $message)*'
                : '${m.content}\n\n*(Engine error: $message)*',
          ),
        );
        ref
            .read(toastControllerProvider.notifier)
            .push(message, WafaToastTone.error);
    }
  }

  bool _isSafeRelativePath(String path) {
    if (path.isEmpty || path.startsWith('/')) return false;
    final segments = path.split('/');
    return !segments.contains('..');
  }

  void _finishStreaming(String sessionId, String messageId) {
    ref.read(sessionsControllerProvider.notifier).updateMessage(
          sessionId,
          messageId,
          (m) => m.isStreaming ? m.copyWith(isStreaming: false) : m,
        );
    if (state.isStreaming) {
      state = const ChatStreamState(isStreaming: false);
    }
  }

  void stopGeneration() {
    _disposeActiveRun();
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
    final activeSessionId =
        ref.read(sessionsControllerProvider).activeSession?.id ?? '';

    unawaited(
      ref.read(agentRepositoryProvider).approveBlueprint(
            sessionId: activeSessionId,
            blueprintId: blueprintId,
          ),
    );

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
    final activeSessionId =
        ref.read(sessionsControllerProvider).activeSession?.id ?? '';
    unawaited(
      ref.read(agentRepositoryProvider).requestBlueprintRevision(
            sessionId: activeSessionId,
            blueprintId: blueprintId,
            feedback: feedback,
          ),
    );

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
