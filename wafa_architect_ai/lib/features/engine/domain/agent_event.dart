import 'package:flutter/foundation.dart';

import '../../chat/domain/chat_models.dart';
import 'tool_activity.dart';

/// Strongly typed SSE event stream contract for Wafa Architect AI.
///
/// Mapped inside `data/` from Server-Sent Events
/// and matched exhaustively in `application/` controllers.
@immutable
sealed class AgentEvent {
  const AgentEvent({required this.timestamp});

  final DateTime timestamp;
}

final class AgentThinkingEvent extends AgentEvent {
  const AgentThinkingEvent({
    required this.message,
    required super.timestamp,
  });

  final String message;
}

final class AgentToolStartEvent extends AgentEvent {
  const AgentToolStartEvent({
    required this.tool,
    required super.timestamp,
  });

  final ToolActivity tool;
}

final class AgentToolEndEvent extends AgentEvent {
  const AgentToolEndEvent({
    required this.toolId,
    required this.status,
    required this.durationLabel,
    this.errorDetails,
    required super.timestamp,
  });

  final String toolId;
  final ToolStatus status;
  final String durationLabel;
  final String? errorDetails;
}

final class AgentTokenEvent extends AgentEvent {
  const AgentTokenEvent({
    required this.delta,
    required super.timestamp,
  });

  final String delta;
}

final class AgentBlueprintEvent extends AgentEvent {
  const AgentBlueprintEvent({
    required this.blueprint,
    required super.timestamp,
  });

  final BlueprintData blueprint;
}

final class AgentFileWrittenEvent extends AgentEvent {
  const AgentFileWrittenEvent({
    required this.workspaceId,
    required this.path,
    required this.content,
    required this.language,
    required super.timestamp,
  });

  final String workspaceId;
  final String path;
  final String content;
  final String language;
}

final class AgentErrorEvent extends AgentEvent {
  const AgentErrorEvent({
    required this.code,
    required this.message,
    required this.recoverable,
    required super.timestamp,
  });

  final String code;
  final String message;
  final bool recoverable;
}

/// Terminal consolidated Markdown reply (`message` SSE frame).
///
/// Streaming clients should only fall back to this when no [AgentTokenEvent]
/// deltas were received for the current turn.
final class AgentMessageEvent extends AgentEvent {
  const AgentMessageEvent({
    required this.markdown,
    required super.timestamp,
  });

  final String markdown;
}

/// Auto-routed model descriptor (`model_routed` SSE frame).
final class AgentModelRoutedEvent extends AgentEvent {
  const AgentModelRoutedEvent({
    required this.id,
    required this.label,
    required this.modelName,
    required this.tier,
    this.specialistRole,
    this.reasoningEffort,
    this.instantMode = false,
    required super.timestamp,
  });

  final String id;
  final String label;
  final String modelName;
  final String tier;
  final String? specialistRole;
  final String? reasoningEffort;
  final bool instantMode;
}

/// Slash-command / mention routing descriptor (`command_routed` SSE frame).
final class AgentCommandRoutedEvent extends AgentEvent {
  const AgentCommandRoutedEvent({
    required this.command,
    this.specialistRole,
    this.resolvedMentions = const [],
    this.attachmentCount = 0,
    required super.timestamp,
  });

  final String command;
  final String? specialistRole;
  final List<String> resolvedMentions;
  final int attachmentCount;
}

/// Concurrent sub-agent lane progress (`agent_progress` SSE frame).
final class AgentProgressEvent extends AgentEvent {
  const AgentProgressEvent({
    required this.role,
    required this.status,
    required super.timestamp,
  });

  final String role;
  final String status;
}

/// Active project directory switched by the agent (`project_changed` frame).
final class AgentProjectChangedEvent extends AgentEvent {
  const AgentProjectChangedEvent({
    required this.activeProjectPath,
    required super.timestamp,
  });

  final String activeProjectPath;
}

/// Per-turn token & cost telemetry (`token_usage` SSE frame).
final class AgentTokenUsageEvent extends AgentEvent {
  const AgentTokenUsageEvent({
    this.modelId,
    required this.modelName,
    required this.inputTokens,
    required this.outputTokens,
    required this.totalTokens,
    required this.estimatedCostUsd,
    required super.timestamp,
  });

  final String? modelId;
  final String modelName;
  final int inputTokens;
  final int outputTokens;
  final int totalTokens;
  final double estimatedCostUsd;
}

/// Automatic model failover (`fallback_triggered` SSE frame).
final class AgentFallbackTriggeredEvent extends AgentEvent {
  const AgentFallbackTriggeredEvent({
    required this.fromModel,
    required this.toModel,
    required this.reason,
    required super.timestamp,
  });

  final String fromModel;
  final String toModel;
  final String reason;
}

/// Destructive/risky action requiring human approval (`approval_required`).
final class AgentApprovalRequiredEvent extends AgentEvent {
  const AgentApprovalRequiredEvent({
    required this.approvalId,
    required this.actionType,
    required this.target,
    required this.reason,
    required super.timestamp,
  });

  final String approvalId;
  final String actionType;
  final String target;
  final String reason;
}

/// A single task inside an orchestrator execution plan wave.
@immutable
class AgentPlanTask {
  const AgentPlanTask({
    required this.id,
    required this.role,
    required this.title,
    this.instructions = '',
    this.dependsOn = const [],
    this.handoffContract = '',
  });

  final String id;
  final String role;
  final String title;
  final String instructions;
  final List<String> dependsOn;
  final String handoffContract;
}

/// A wave of tasks inside an orchestrator execution plan.
@immutable
class AgentPlanWave {
  const AgentPlanWave({
    required this.wave,
    required this.tasks,
    this.parallel = true,
  });

  final int wave;
  final List<AgentPlanTask> tasks;
  final bool parallel;
}

/// Execution plan awaiting user approval (`plan_approval_required` frame).
final class AgentPlanApprovalRequiredEvent extends AgentEvent {
  const AgentPlanApprovalRequiredEvent({
    required this.planId,
    required this.projectPath,
    required this.goal,
    required this.summary,
    this.waves = const [],
    this.estimatedCostUsd,
    required super.timestamp,
  });

  final String planId;
  final String projectPath;
  final String goal;
  final String summary;
  final List<AgentPlanWave> waves;
  final double? estimatedCostUsd;
}

/// Agent-to-agent handoff in the execution DAG (`handoff_triggered` frame).
final class AgentHandoffTriggeredEvent extends AgentEvent {
  const AgentHandoffTriggeredEvent({
    required this.planId,
    required this.fromTaskId,
    required this.fromRole,
    required this.toTaskId,
    required this.toRole,
    required this.contextSummary,
    required super.timestamp,
  });

  final String planId;
  final String fromTaskId;
  final String fromRole;
  final String toTaskId;
  final String toRole;
  final String contextSummary;
}

/// Runtime guardrail trip (`guardrail_triggered` SSE frame).
final class AgentGuardrailTriggeredEvent extends AgentEvent {
  const AgentGuardrailTriggeredEvent({
    required this.rule,
    required this.detail,
    required super.timestamp,
  });

  final String rule;
  final String detail;
}
