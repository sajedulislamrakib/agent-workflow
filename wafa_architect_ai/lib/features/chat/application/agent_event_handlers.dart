import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/posix_path.dart';
import '../../../core/widgets/wafa_toast.dart';
import '../../engine/domain/agent_event.dart';
import '../../engine/domain/agent_role.dart';
import '../../engine/domain/tool_activity.dart';
import '../../orchestrator/domain/orchestrator_models.dart';
import '../../sessions/application/sessions_controller.dart';
import '../../shell/application/layout_controller.dart';
import '../../workspace/application/workspace_controller.dart';
import '../domain/chat_models.dart';

/// Mutable per-stream context shared by every [AgentEventHandler] for one turn.
///
/// Holds the tool-start timestamps and the "incremental tokens already arrived"
/// flag that previously lived on the controller, so handlers stay stateless.
class ChatTurn {
  ChatTurn({
    required this.ref,
    required this.sessionId,
    required this.messageId,
  });

  final Ref ref;
  final String sessionId;
  final String messageId;

  final Map<String, DateTime> toolStartTimes = {};
  bool receivedTokenFrames = false;

  /// Coalesces bursty SSE token deltas into at most one state update per
  /// [_tokenFlushInterval], so a fast local model cannot force a full
  /// widget-tree rebuild per token. Non-token events flush first to
  /// preserve ordering.
  static const Duration _tokenFlushInterval = Duration(milliseconds: 16);

  /// Balance of a raw tool-call JSON object currently being eaten
  /// (see [looksLikeToolCallJson] usage in [queueToken]): >0 while
  /// inside `{ … "name" … "arguments" … }`, 0 otherwise.
  int _toolCallJsonDepth = 0;
  final StringBuffer _toolCallJsonBuffer = StringBuffer();

  final StringBuffer _pendingTokens = StringBuffer();
  Timer? _tokenTimer;
  bool _disposed = false;

  /// Buffers one token delta; flushes on the frame-budget timer.
  ///
  /// Raw tool-call JSON narrated by the model is eaten (never rendered
  /// as prose): once a buffer pass looks like `{"name":…,"arguments":…}`,
  /// subsequent deltas are swallowed until the braces balance, then
  /// prose resumes. See [looksLikeToolCallJson].
  void queueToken(String delta) {
    if (delta.isEmpty || _disposed) return;
    receivedTokenFrames = true;

    if (_toolCallJsonDepth > 0) {
      _toolCallJsonBuffer.write(delta);
      _updateToolCallJsonDepth(delta);
      return;
    }

    final candidate = '$_pendingTokens$delta';
    // Only the leading-edge (nothing flushed yet, or the tail is a fresh
    // object) can start tool-call JSON — prose that happens to contain a
    // `{` mid-sentence is untouched.
    final leadingObject = candidate.trimLeft().startsWith('{');
    if (leadingObject && looksLikeToolCallJson(candidate)) {
      // Whole "object" arrived in one delta: eat it entirely.
      _updateToolCallJsonDepth(delta);
      if (_toolCallJsonDepth == 0) _toolCallJsonBuffer.clear();
      return;
    }
    if (leadingObject && candidate.contains('"name"')) {
      // Partial object (streaming in): start eating from here.
      _toolCallJsonBuffer
        ..clear()
        ..write(candidate);
      _updateToolCallJsonDepth(candidate);
      _pendingTokens.clear();
      return;
    }

    _pendingTokens.write(delta);
    _tokenTimer ??= Timer(_tokenFlushInterval, flushTokens);
  }

  /// Tracks `{`/`}` balance for the tool-call JSON being eaten.
  /// Resets the buffer when the object closes.
  void _updateToolCallJsonDepth(String chunk) {
    for (final ch in chunk.codeUnits) {
      if (ch == 0x7B) {
        // '{'
        _toolCallJsonDepth++;
      } else if (ch == 0x7D) {
        // '}'
        if (_toolCallJsonDepth > 0) _toolCallJsonDepth--;
      }
    }
    if (_toolCallJsonDepth == 0) _toolCallJsonBuffer.clear();
  }

  /// Applies any buffered token text as a single message update.
  void flushTokens() {
    _tokenTimer?.cancel();
    _tokenTimer = null;
    if (_pendingTokens.isEmpty || _disposed) return;
    final text = _pendingTokens.toString();
    _pendingTokens.clear();
    ref
        .read(sessionsControllerProvider.notifier)
        .updateMessage(
          sessionId,
          messageId,
          (m) => m.copyWith(content: '${m.content}$text'),
        );
  }

  /// Cancels the pending flush timer (stream cancelled/stopped/disposed).
  void dispose() {
    _disposed = true;
    _tokenTimer?.cancel();
    _tokenTimer = null;
    _pendingTokens.clear();
  }

  void update(ChatMessage Function(ChatMessage current) update) {
    // Preserve event ordering: buffered tokens land before this update.
    flushTokens();
    ref
        .read(sessionsControllerProvider.notifier)
        .updateMessage(sessionId, messageId, update);
  }

  void toast(String message, [WafaToastTone tone = WafaToastTone.info]) {
    ref.read(toastControllerProvider.notifier).push(message, tone);
  }
}

/// Strategy for one `AgentEvent` variant. Handlers are registered in
/// [AgentEventRegistry] so a new SSE event only needs a new handler class
/// (Open/Closed), never an edit to a growing switch statement.
abstract interface class AgentEventHandler {
  bool handles(AgentEvent event);
  void handle(ChatTurn turn, AgentEvent event);
}

/// True when [text] looks like a raw model-emitted tool-call JSON object
/// (`{"name":"search","arguments":{...}}`) rather than prose. Local
/// models sometimes narrate tool calls as tokens; rendering that verbatim
/// leaks structured noise into the chat, so it is eaten in
/// [ChatTurn.queueToken] instead of being shown.
bool looksLikeToolCallJson(String text) {
  final trimmed = text.trim();
  if (!trimmed.startsWith('{') || !trimmed.endsWith('}')) return false;
  return trimmed.contains('"name"') && trimmed.contains('"arguments"');
}

/// Upserts an agent lane by role, preserving order and updating status/active.
List<AgentLaneInfo> upsertAgentLane(
  List<AgentLaneInfo> lanes,
  String role,
  String status, {
  bool active = true,
}) {
  final normalized = role.trim().toLowerCase();
  if (normalized.isEmpty) return lanes;
  final next = List<AgentLaneInfo>.from(lanes);
  final index = next.indexWhere((lane) => lane.role == normalized);
  if (index >= 0) {
    next[index] = next[index].copyWith(status: status, active: active);
  } else {
    next.add(AgentLaneInfo(role: normalized, status: status, active: active));
  }
  return next;
}

class _ThinkingHandler implements AgentEventHandler {
  const _ThinkingHandler();
  @override
  bool handles(AgentEvent event) => event is AgentThinkingEvent;
  @override
  void handle(ChatTurn turn, AgentEvent event) {
    final e = event as AgentThinkingEvent;
    // Thinking is the live status while streaming — always surface it
    // (previously dropped once any tool had started).
    turn.update((m) => m.copyWith(activitySummary: e.message));
  }
}

class _ToolStartHandler implements AgentEventHandler {
  const _ToolStartHandler();
  @override
  bool handles(AgentEvent event) => event is AgentToolStartEvent;
  @override
  void handle(ChatTurn turn, AgentEvent event) {
    final tool = (event as AgentToolStartEvent).tool;
    turn.toolStartTimes[tool.id] = DateTime.now();
    turn.update((m) {
      final idx = m.activities.indexWhere((a) => a.id == tool.id);
      final nextActivities = idx >= 0
          ? [
              for (var i = 0; i < m.activities.length; i++)
                if (i == idx) tool else m.activities[i],
            ]
          : [...m.activities, tool];
      // Live status: the tool the agent is running right now.
      return m.copyWith(
        activities: nextActivities,
        activitySummary: tool.label,
      );
    });
  }
}

class _ToolEndHandler implements AgentEventHandler {
  const _ToolEndHandler();
  @override
  bool handles(AgentEvent event) => event is AgentToolEndEvent;
  @override
  void handle(ChatTurn turn, AgentEvent event) {
    final e = event as AgentToolEndEvent;
    final startedAt = turn.toolStartTimes.remove(e.toolId);
    final resolvedDuration = e.durationLabel.isNotEmpty
        ? e.durationLabel
        : startedAt != null
        ? '${(DateTime.now().difference(startedAt).inMilliseconds / 1000.0).toStringAsFixed(1)}s'
        : '';
    turn.update((m) {
      final nextActivities = [
        for (final a in m.activities)
          if (a.id == e.toolId)
            a.copyWith(
              status: e.status,
              durationLabel: resolvedDuration,
              errorDetails: e.errorDetails,
            )
          else
            a,
      ];
      final allFinished = nextActivities.every(
        (a) => a.status == ToolStatus.done || a.status == ToolStatus.failed,
      );
      return m.copyWith(
        activities: nextActivities,
        // Keep the live tool label until every tool is done; then the
        // stable "Used N tools" summary takes over.
        activitySummary: allFinished
            ? 'Used ${nextActivities.length} tools'
            : m.activitySummary,
      );
    });
  }
}

class _TokenHandler implements AgentEventHandler {
  const _TokenHandler();
  @override
  bool handles(AgentEvent event) => event is AgentTokenEvent;
  @override
  void handle(ChatTurn turn, AgentEvent event) {
    turn.queueToken((event as AgentTokenEvent).delta);
  }
}

class _MessageHandler implements AgentEventHandler {
  const _MessageHandler();
  @override
  bool handles(AgentEvent event) => event is AgentMessageEvent;
  @override
  void handle(ChatTurn turn, AgentEvent event) {
    if (turn.receivedTokenFrames) return;
    final markdown = (event as AgentMessageEvent).markdown;
    turn.update(
      (m) => m.copyWith(content: markdown.isEmpty ? m.content : markdown),
    );
  }
}

class _ModelRoutedHandler implements AgentEventHandler {
  const _ModelRoutedHandler();
  @override
  bool handles(AgentEvent event) => event is AgentModelRoutedEvent;
  @override
  void handle(ChatTurn turn, AgentEvent event) {
    final e = event as AgentModelRoutedEvent;
    // Live status: "Supervisor · qwen2.5-coder:7b (High)" so the user
    // sees WHICH agent is working and on WHICH model, even with no tools.
    final roleLabel = e.specialistRole != null && e.specialistRole!.isNotEmpty
        ? agentRoleLabel(e.specialistRole!)
        : e.label;
    final effort = e.reasoningEffort;
    final modelPart = e.modelName.isNotEmpty ? e.modelName : e.label;
    final statusLine =
        '$roleLabel · $modelPart'
        '${effort != null && effort.isNotEmpty && effort.toLowerCase() != 'auto' ? ' ($effort)' : ''}'
        '${e.instantMode ? ' · Fast' : ''}';
    turn.update(
      (m) => m.copyWith(
        activitySummary: statusLine,
        modelRoute: ModelRouteInfo(
          id: e.id,
          label: e.label,
          modelName: e.modelName,
          tier: e.tier,
          specialistRole: e.specialistRole,
          reasoningEffort: e.reasoningEffort,
          instantMode: e.instantMode,
        ),
        lanes: e.specialistRole == null || e.specialistRole!.isEmpty
            ? m.lanes
            : upsertAgentLane(
                m.lanes,
                e.specialistRole!,
                'Routed · ${e.modelName}',
              ),
      ),
    );
  }
}

class _CommandRoutedHandler implements AgentEventHandler {
  const _CommandRoutedHandler();
  @override
  bool handles(AgentEvent event) => event is AgentCommandRoutedEvent;
  @override
  void handle(ChatTurn turn, AgentEvent event) {
    final e = event as AgentCommandRoutedEvent;
    // Live status: "/debug · Debugger" — shows routing before the model
    // and any tools arrive. The following model_routed refines it.
    final role = e.specialistRole;
    final statusLine = role != null && role.isNotEmpty
        ? '${e.command} · ${agentRoleLabel(role)}'
        : e.command;
    turn.update(
      (m) => m.copyWith(
        activitySummary: statusLine,
        commandRoute: CommandRouteInfo(
          command: e.command,
          specialistRole: e.specialistRole,
          resolvedMentions: e.resolvedMentions,
          attachmentCount: e.attachmentCount,
        ),
        lanes: role == null || role.isEmpty
            ? m.lanes
            : upsertAgentLane(m.lanes, role, 'Routed'),
      ),
    );
  }
}

class _ProgressHandler implements AgentEventHandler {
  const _ProgressHandler();
  @override
  bool handles(AgentEvent event) => event is AgentProgressEvent;
  @override
  void handle(ChatTurn turn, AgentEvent event) {
    final e = event as AgentProgressEvent;
    turn.update(
      (m) => m.copyWith(
        activitySummary: '${agentRoleLabel(e.role)} · ${e.status}',
        lanes: upsertAgentLane(m.lanes, e.role, e.status),
      ),
    );
  }
}

class _TokenUsageHandler implements AgentEventHandler {
  const _TokenUsageHandler();
  @override
  bool handles(AgentEvent event) => event is AgentTokenUsageEvent;
  @override
  void handle(ChatTurn turn, AgentEvent event) {
    final e = event as AgentTokenUsageEvent;
    turn.update(
      (m) => m.copyWith(
        tokenUsage: TokenUsageInfo(
          modelId: e.modelId,
          modelName: e.modelName,
          inputTokens: e.inputTokens,
          outputTokens: e.outputTokens,
          totalTokens: e.totalTokens,
          estimatedCostUsd: e.estimatedCostUsd,
        ),
      ),
    );
  }
}

class _ProjectChangedHandler implements AgentEventHandler {
  const _ProjectChangedHandler();
  @override
  bool handles(AgentEvent event) => event is AgentProjectChangedEvent;
  @override
  void handle(ChatTurn turn, AgentEvent event) {
    final path = (event as AgentProjectChangedEvent).activeProjectPath;
    if (path.isNotEmpty) {
      unawaited(
        turn.ref
            .read(workspaceControllerProvider.notifier)
            .applyProjectChanged(path),
      );
    }
    turn.toast('Active project switched → $path');
  }
}

class _FallbackHandler implements AgentEventHandler {
  const _FallbackHandler();
  @override
  bool handles(AgentEvent event) => event is AgentFallbackTriggeredEvent;
  @override
  void handle(ChatTurn turn, AgentEvent event) {
    final e = event as AgentFallbackTriggeredEvent;
    turn.update(
      (m) => m.copyWith(
        fallback: FallbackInfo(
          fromModel: e.fromModel,
          toModel: e.toModel,
          reason: e.reason,
        ),
      ),
    );
    turn.toast(
      'Model fallback: ${e.fromModel} → ${e.toModel} (${e.reason})',
      WafaToastTone.warning,
    );
  }
}

class _ApprovalRequiredHandler implements AgentEventHandler {
  const _ApprovalRequiredHandler();
  @override
  bool handles(AgentEvent event) => event is AgentApprovalRequiredEvent;
  @override
  void handle(ChatTurn turn, AgentEvent event) {
    final e = event as AgentApprovalRequiredEvent;
    turn.update(
      (m) => m.copyWith(
        approvalRequest: ApprovalItem(
          id: e.approvalId,
          actionType: e.actionType,
          target: e.target,
          reason: e.reason,
        ),
      ),
    );
    turn.toast(
      'Approval required (${e.actionType}): ${e.target} — ${e.reason}',
      WafaToastTone.warning,
    );
  }
}

class _PlanApprovalRequiredHandler implements AgentEventHandler {
  const _PlanApprovalRequiredHandler();
  @override
  bool handles(AgentEvent event) => event is AgentPlanApprovalRequiredEvent;
  @override
  void handle(ChatTurn turn, AgentEvent event) {
    final e = event as AgentPlanApprovalRequiredEvent;
    turn.update(
      (m) => m.copyWith(
        planApproval: ExecutionPlan(
          planId: e.planId,
          status: PlanStatus.awaitingApproval,
          projectPath: e.projectPath,
          goal: e.goal,
          analysis: e.summary,
          waves: [
            for (final w in e.waves)
              PlanWave(
                wave: w.wave,
                parallel: w.parallel,
                tasks: [
                  for (final t in w.tasks)
                    PlanTask(
                      id: t.id,
                      role: t.role,
                      title: t.title,
                      instructions: t.instructions,
                      dependsOn: t.dependsOn,
                      handoffContract: t.handoffContract,
                    ),
                ],
              ),
          ],
          estimatedCostUsd: e.estimatedCostUsd,
        ),
      ),
    );
    turn.toast('Execution plan ready for approval: ${e.goal}');
  }
}

class _HandoffHandler implements AgentEventHandler {
  const _HandoffHandler();
  @override
  bool handles(AgentEvent event) => event is AgentHandoffTriggeredEvent;
  @override
  void handle(ChatTurn turn, AgentEvent event) {
    final e = event as AgentHandoffTriggeredEvent;
    turn.update(
      (m) => m.copyWith(
        handoffs: [
          ...m.handoffs,
          HandoffInfo(
            fromRole: e.fromRole,
            toRole: e.toRole,
            contextSummary: e.contextSummary,
          ),
        ],
      ),
    );
    turn.toast('Agent handoff: ${e.fromRole} → ${e.toRole}');
  }
}

class _GuardrailHandler implements AgentEventHandler {
  const _GuardrailHandler();
  @override
  bool handles(AgentEvent event) => event is AgentGuardrailTriggeredEvent;
  @override
  void handle(ChatTurn turn, AgentEvent event) {
    final e = event as AgentGuardrailTriggeredEvent;
    turn.update(
      (m) => m.copyWith(
        guardrails: [
          ...m.guardrails,
          GuardrailInfo(rule: e.rule, detail: e.detail),
        ],
      ),
    );
    turn.toast('Guardrail [${e.rule}]: ${e.detail}', WafaToastTone.warning);
  }
}

class _BlueprintHandler implements AgentEventHandler {
  const _BlueprintHandler();
  @override
  bool handles(AgentEvent event) => event is AgentBlueprintEvent;
  @override
  void handle(ChatTurn turn, AgentEvent event) {
    turn.update(
      (m) => m.copyWith(blueprint: (event as AgentBlueprintEvent).blueprint),
    );
  }
}

class _FileWrittenHandler implements AgentEventHandler {
  const _FileWrittenHandler();
  @override
  bool handles(AgentEvent event) => event is AgentFileWrittenEvent;
  @override
  void handle(ChatTurn turn, AgentEvent event) {
    final e = event as AgentFileWrittenEvent;
    if (!isSafeRelativePath(e.path)) return;
    turn.ref
        .read(workspaceControllerProvider.notifier)
        .markFileWritten(e.workspaceId, e.path, e.content, e.language);
  }
}

class _ErrorHandler implements AgentEventHandler {
  const _ErrorHandler();
  @override
  bool handles(AgentEvent event) => event is AgentErrorEvent;
  @override
  void handle(ChatTurn turn, AgentEvent event) {
    final message = (event as AgentErrorEvent).message;
    turn.update(
      (m) => m.copyWith(
        isStreaming: false,
        content: m.content.isEmpty
            ? '*(Engine error: $message)*'
            : '${m.content}\n\n*(Engine error: $message)*',
      ),
    );
    turn.toast(message, WafaToastTone.error);
  }
}

/// Ordered registry of [AgentEventHandler]s. Dispatch stops at the first handler
/// that claims the event.
abstract final class AgentEventRegistry {
  static const List<AgentEventHandler> handlers = [
    _ThinkingHandler(),
    _ToolStartHandler(),
    _ToolEndHandler(),
    _TokenHandler(),
    _MessageHandler(),
    _ModelRoutedHandler(),
    _CommandRoutedHandler(),
    _ProgressHandler(),
    _TokenUsageHandler(),
    _ProjectChangedHandler(),
    _FallbackHandler(),
    _ApprovalRequiredHandler(),
    _PlanApprovalRequiredHandler(),
    _HandoffHandler(),
    _GuardrailHandler(),
    _BlueprintHandler(),
    _FileWrittenHandler(),
    _ErrorHandler(),
  ];

  static void dispatch(ChatTurn turn, AgentEvent event) {
    for (final handler in handlers) {
      if (handler.handles(event)) {
        handler.handle(turn, event);
        return;
      }
    }
  }
}
