import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/wafa_toast.dart';
import '../../agile/application/backlog_controller.dart';
import '../../agile/domain/agile_models.dart';
import '../../engine/application/engine_controller.dart';
import '../../engine/domain/agent_event.dart';
import '../../engine/domain/agent_repository.dart';
import '../../engine/domain/tool_activity.dart';
import '../../sessions/application/sessions_controller.dart';
import '../../shell/application/layout_controller.dart';
import '../../workspace/application/workspace_controller.dart';
import '../domain/chat_models.dart';
import 'agent_event_handlers.dart';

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

/// Orchestrates one streaming turn: appends messages, binds the cancel token,
/// and forwards each `AgentEvent` to the [AgentEventRegistry] strategy handlers.
class ChatController extends Notifier<ChatStreamState> {
  StreamSubscription<AgentEvent>? _streamSub;
  AgentCancellationToken? _cancelToken;
  ChatTurn? _turn;

  @override
  ChatStreamState build() {
    ref.onDispose(_disposeActiveRun);
    // Drive approved Blueprint phase progress from backend backlog state
    // instead of locally simulated timers.
    ref.listen<BacklogState>(backlogControllerProvider, (_, next) {
      _syncBlueprintsWithBacklog(next.items);
    });
    return const ChatStreamState();
  }

  void _disposeActiveRun() {
    // Land any buffered token text before the turn is torn down.
    _turn?.flushTokens();
    _turn?.dispose();
    _turn = null;
    _cancelToken?.cancel();
    _cancelToken = null;
    unawaited(_streamSub?.cancel());
    _streamSub = null;
  }

  void sendPrompt(
    String prompt,
    List<String> mentions, {
    bool fastMode = false,
    String activeProjectPath = '',
    String activeWorkspaceId = 'ws-wafa-architect',
    List<ChatAttachment> attachments = const [],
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
      attachedContext: mentions,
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
    sessionsNotifier.appendMessages(targetSessionId, [
      userMessage,
      initialAssistant,
    ], deriveTitleFromPrompt: derivedTitle);

    final token = AgentCancellationToken();
    _cancelToken = token;
    final sessionId = targetSessionId;
    _turn = ChatTurn(ref: ref, sessionId: sessionId, messageId: assistantMsgId);
    state = ChatStreamState(
      isStreaming: true,
      activeStreamingSessionId: sessionId,
      activeStreamingMessageId: assistantMsgId,
    );

    final modelContext = ref.read(modelContextProvider);
    final repo = ref.read(agentRepositoryProvider);
    final stream = repo.sendPrompt(
      sessionId: sessionId,
      message: prompt,
      activeProjectPath: activeProjectPath,
      // Empty modelId = Auto Smart Routing; send null so the backend routes.
      modelId: modelContext.modelId.isEmpty ? null : modelContext.modelId,
      fastMode: fastMode || modelContext.fastMode,
      mentions: mentions,
      attachments: attachments,
      cancelToken: token,
    );

    _streamSub = stream.listen(
      (event) {
        final turn = _turn;
        if (turn != null) AgentEventRegistry.dispatch(turn, event);
      },
      onError: (Object error) {
        _finishStreaming(sessionId, assistantMsgId);
        ref
            .read(toastControllerProvider.notifier)
            .push('Stream failed: $error', WafaToastTone.error);
      },
      onDone: () {
        _finishStreaming(sessionId, assistantMsgId);
        unawaited(ref.read(workspaceControllerProvider.notifier).refresh());
      },
      cancelOnError: false,
    );
  }

  List<AgentLaneInfo> _settleLanes(List<AgentLaneInfo> lanes) => [
    for (final lane in lanes) lane.active ? lane.copyWith(active: false) : lane,
  ];

  void _finishStreaming(String sessionId, String messageId) {
    _turn?.flushTokens();
    ref
        .read(sessionsControllerProvider.notifier)
        .updateMessage(
          sessionId,
          messageId,
          (m) => m.isStreaming
              ? m.copyWith(isStreaming: false, lanes: _settleLanes(m.lanes))
              : m,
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
      ref
          .read(sessionsControllerProvider.notifier)
          .updateMessage(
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
                    a.copyWith(
                      status: ToolStatus.done,
                      durationLabel: 'stopped',
                    )
                  else
                    a,
              ],
              lanes: _settleLanes(m.lanes),
            ),
          );
    }
    state = const ChatStreamState(isStreaming: false);
    ref
        .read(toastControllerProvider.notifier)
        .push('Stopped generation', WafaToastTone.warning);
  }

  void approveBlueprint(String blueprintId) {
    unawaited(_enqueueBlueprintBuild(blueprintId));
  }

  /// Approves a blueprint by enqueueing it on the backend Agile backlog, then
  /// links the created backlog item so its live status drives phase progress.
  Future<void> _enqueueBlueprintBuild(String blueprintId) async {
    final sessionsNotifier = ref.read(sessionsControllerProvider.notifier);
    final toastNotifier = ref.read(toastControllerProvider.notifier);

    final blueprint = _findBlueprint(blueprintId);
    if (blueprint == null) return;

    sessionsNotifier.updateBlueprint(
      blueprintId,
      (bp) => bp.copyWith(status: BlueprintStatus.building),
    );
    toastNotifier.push('Blueprint approved — queueing build...');

    final item = await ref
        .read(backlogControllerProvider.notifier)
        .enqueue(
          title: blueprint.projectName,
          requirements: blueprint.summary,
          priority: BacklogPriority.high,
          executionMode: BacklogExecutionMode.sdlc,
        );
    if (item == null) {
      sessionsNotifier.updateBlueprint(
        blueprintId,
        (bp) => bp.copyWith(status: BlueprintStatus.awaitingApproval),
      );
      toastNotifier.push(
        'Failed to queue blueprint build',
        WafaToastTone.error,
      );
      return;
    }
    sessionsNotifier.updateBlueprint(
      blueprintId,
      (bp) =>
          bp.copyWith(status: BlueprintStatus.building, backlogItemId: item.id),
    );
  }

  BlueprintData? _findBlueprint(String blueprintId) {
    for (final s in ref.read(sessionsControllerProvider).sessions) {
      for (final m in s.messages) {
        if (m.blueprint?.id == blueprintId) return m.blueprint;
      }
    }
    return null;
  }

  /// Reflects backend backlog status onto any linked blueprint's phases.
  void _syncBlueprintsWithBacklog(List<BacklogItem> items) {
    if (items.isEmpty) return;
    final sessionsNotifier = ref.read(sessionsControllerProvider.notifier);
    for (final item in items) {
      sessionsNotifier.updateBlueprintsByBacklogItem(
        item.id,
        (bp) => bp.copyWith(
          status: _blueprintStatusFor(item.status),
          phases: _phasesForBacklog(bp.phases, item.status),
          revisionNote:
              item.status == BacklogStatus.failed && item.summary.isNotEmpty
              ? item.summary
              : bp.revisionNote,
        ),
      );
    }
  }

  BlueprintStatus _blueprintStatusFor(BacklogStatus status) => switch (status) {
    BacklogStatus.queued ||
    BacklogStatus.inProgress => BlueprintStatus.building,
    BacklogStatus.completed => BlueprintStatus.done,
    BacklogStatus.failed => BlueprintStatus.awaitingApproval,
  };

  List<BlueprintPhase> _phasesForBacklog(
    List<BlueprintPhase> phases,
    BacklogStatus status,
  ) {
    return [
      for (final p in phases)
        switch (status) {
          BacklogStatus.queued => p.copyWith(status: PhaseStatus.pending),
          BacklogStatus.inProgress || BacklogStatus.failed =>
            p.number <= 2
                ? p.copyWith(
                    status: PhaseStatus.done,
                    items: [for (final it in p.items) it.copyWith(done: true)],
                  )
                : p.number == 3
                ? p.copyWith(status: PhaseStatus.running)
                : p.copyWith(status: PhaseStatus.pending),
          BacklogStatus.completed => p.copyWith(
            status: PhaseStatus.done,
            items: [for (final it in p.items) it.copyWith(done: true)],
          ),
        },
    ];
  }

  void requestRevision(String blueprintId, String feedback) {
    final activeSessionId =
        ref.read(sessionsControllerProvider).activeSession?.id ?? '';
    unawaited(
      ref
          .read(agentRepositoryProvider)
          .requestBlueprintRevision(
            sessionId: activeSessionId,
            blueprintId: blueprintId,
            feedback: feedback,
          ),
    );

    ref
        .read(sessionsControllerProvider.notifier)
        .updateBlueprint(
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
}
