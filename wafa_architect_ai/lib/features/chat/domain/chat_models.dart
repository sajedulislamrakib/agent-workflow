import 'package:flutter/foundation.dart';

import '../../engine/domain/tool_activity.dart';
import '../../orchestrator/domain/orchestrator_models.dart';

enum BlueprintStatus {
  draft('Draft'),
  awaitingApproval('Awaiting approval'),
  building('Building'),
  done('Done');

  const BlueprintStatus(this.label);
  final String label;
}

enum PhaseStatus { pending, running, done }

@immutable
class BlueprintPhaseItem {
  const BlueprintPhaseItem({
    required this.id,
    required this.label,
    required this.done,
  });

  final String id;
  final String label;
  final bool done;

  BlueprintPhaseItem copyWith({String? id, String? label, bool? done}) {
    return BlueprintPhaseItem(
      id: id ?? this.id,
      label: label ?? this.label,
      done: done ?? this.done,
    );
  }
}

@immutable
class BlueprintPhase {
  const BlueprintPhase({
    required this.id,
    required this.number,
    required this.title,
    required this.fileCount,
    required this.status,
    required this.items,
  });

  final String id;
  final int number;
  final String title;
  final int fileCount;
  final PhaseStatus status;
  final List<BlueprintPhaseItem> items;

  BlueprintPhase copyWith({
    String? id,
    int? number,
    String? title,
    int? fileCount,
    PhaseStatus? status,
    List<BlueprintPhaseItem>? items,
  }) {
    return BlueprintPhase(
      id: id ?? this.id,
      number: number ?? this.number,
      title: title ?? this.title,
      fileCount: fileCount ?? this.fileCount,
      status: status ?? this.status,
      items: items ?? this.items,
    );
  }
}

@immutable
class BlueprintData {
  const BlueprintData({
    required this.id,
    required this.projectName,
    required this.summary,
    required this.stack,
    required this.status,
    required this.phases,
    this.revisionNote,
    this.backlogItemId,
  });

  final String id;
  final String projectName;
  final String summary;
  final List<String> stack;
  final BlueprintStatus status;
  final List<BlueprintPhase> phases;
  final String? revisionNote;

  /// Agile backlog item id created when the blueprint is approved, used to
  /// drive live phase progression from backend queue state.
  final String? backlogItemId;

  BlueprintData copyWith({
    String? id,
    String? projectName,
    String? summary,
    List<String>? stack,
    BlueprintStatus? status,
    List<BlueprintPhase>? phases,
    String? revisionNote,
    String? backlogItemId,
  }) {
    return BlueprintData(
      id: id ?? this.id,
      projectName: projectName ?? this.projectName,
      summary: summary ?? this.summary,
      stack: stack ?? this.stack,
      status: status ?? this.status,
      phases: phases ?? this.phases,
      revisionNote: revisionNote ?? this.revisionNote,
      backlogItemId: backlogItemId ?? this.backlogItemId,
    );
  }
}

enum ChatRole { user, assistant }

/// Multimodal chat attachment serialized into `POST /api/chat/stream`.
@immutable
class ChatAttachment {
  const ChatAttachment({
    required this.name,
    required this.mimeType,
    this.base64Data,
    this.textContent,
  });

  final String name;
  final String mimeType;
  final String? base64Data;
  final String? textContent;

  Map<String, dynamic> toJson() => {
    'name': name,
    'mimeType': mimeType,
    if (base64Data != null) 'base64Data': base64Data,
    if (textContent != null) 'textContent': textContent,
  };
}

/// Compact auto-routed model descriptor derived from the `model_routed` SSE event.
@immutable
class ModelRouteInfo {
  const ModelRouteInfo({
    required this.id,
    required this.label,
    required this.modelName,
    required this.tier,
    this.specialistRole,
    this.reasoningEffort,
    this.instantMode = false,
  });

  final String id;
  final String label;
  final String modelName;
  final String tier;
  final String? specialistRole;
  final String? reasoningEffort;
  final bool instantMode;

  String get badgeLabel => tier.isEmpty ? label : '$label • $tier';
}

/// Active slash-command routing descriptor from the `command_routed` SSE event.
@immutable
class CommandRouteInfo {
  const CommandRouteInfo({
    required this.command,
    this.specialistRole,
    this.resolvedMentions = const [],
    this.attachmentCount = 0,
  });

  final String command;
  final String? specialistRole;
  final List<String> resolvedMentions;
  final int attachmentCount;

  String get badgeLabel => specialistRole == null || specialistRole!.isEmpty
      ? command
      : '$command • ${_humanizeRole(specialistRole!)}';

  static String _humanizeRole(String role) {
    if (role.isEmpty) return role;
    return '${role[0].toUpperCase()}${role.substring(1)}';
  }
}

/// Per-turn token & cost telemetry from the `token_usage` SSE event.
@immutable
class TokenUsageInfo {
  const TokenUsageInfo({
    this.modelId,
    required this.modelName,
    required this.inputTokens,
    required this.outputTokens,
    required this.totalTokens,
    required this.estimatedCostUsd,
  });

  final String? modelId;
  final String modelName;
  final int inputTokens;
  final int outputTokens;
  final int totalTokens;
  final double estimatedCostUsd;

  String get tokensLabel {
    final t = totalTokens;
    if (t >= 1000) {
      final k = (t / 1000).toStringAsFixed(1);
      return '${k}k tokens';
    }
    return '$t tokens';
  }

  String get pill =>
      '$tokensLabel • \$${estimatedCostUsd.toStringAsFixed(4)} • $modelName';
}

/// Auto model failover surfaced from the `fallback_triggered` SSE event.
@immutable
class FallbackInfo {
  const FallbackInfo({
    required this.fromModel,
    required this.toModel,
    required this.reason,
  });

  final String fromModel;
  final String toModel;
  final String reason;

  String get badgeLabel => 'Fallback • $toModel';
}

/// An agent-to-agent handoff surfaced from the `handoff_triggered` SSE event.
@immutable
class HandoffInfo {
  const HandoffInfo({
    required this.fromRole,
    required this.toRole,
    required this.contextSummary,
  });

  final String fromRole;
  final String toRole;
  final String contextSummary;

  String get label => '$fromRole → $toRole';
}

/// A runtime guardrail trip surfaced from the `guardrail_triggered` SSE event.
@immutable
class GuardrailInfo {
  const GuardrailInfo({required this.rule, required this.detail});

  final String rule;
  final String detail;
}

/// A specialist agent lane surfaced from `agent_progress` / `model_routed`.
@immutable
class AgentLaneInfo {
  const AgentLaneInfo({
    required this.role,
    required this.status,
    this.active = true,
  });

  /// Engine role id (`orchestrator`, `backend`, `qa`, ...).
  final String role;
  final String status;
  final bool active;

  AgentLaneInfo copyWith({String? status, bool? active}) {
    return AgentLaneInfo(
      role: role,
      status: status ?? this.status,
      active: active ?? this.active,
    );
  }
}

@immutable
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.timestamp,
    this.activities = const [],
    this.activitySummary,
    this.activitiesExpandedDefault = false,
    this.blueprint,
    this.isStreaming = false,
    this.attachedContext = const [],
    this.modelRoute,
    this.commandRoute,
    this.tokenUsage,
    this.lanes = const [],
    this.fallback,
    this.planApproval,
    this.approvalRequest,
    this.handoffs = const [],
    this.guardrails = const [],
  });

  final String id;
  final ChatRole role;
  final String content;
  final String timestamp;
  final List<ToolActivity> activities;
  final String? activitySummary;
  final bool activitiesExpandedDefault;
  final BlueprintData? blueprint;
  final bool isStreaming;
  final List<String> attachedContext;
  final ModelRouteInfo? modelRoute;
  final CommandRouteInfo? commandRoute;
  final TokenUsageInfo? tokenUsage;
  final List<AgentLaneInfo> lanes;
  final FallbackInfo? fallback;
  final ExecutionPlan? planApproval;
  final ApprovalItem? approvalRequest;
  final List<HandoffInfo> handoffs;
  final List<GuardrailInfo> guardrails;

  ChatMessage copyWith({
    String? id,
    ChatRole? role,
    String? content,
    String? timestamp,
    List<ToolActivity>? activities,
    String? activitySummary,
    bool? activitiesExpandedDefault,
    BlueprintData? blueprint,
    bool? isStreaming,
    List<String>? attachedContext,
    ModelRouteInfo? modelRoute,
    CommandRouteInfo? commandRoute,
    TokenUsageInfo? tokenUsage,
    List<AgentLaneInfo>? lanes,
    FallbackInfo? fallback,
    ExecutionPlan? planApproval,
    ApprovalItem? approvalRequest,
    List<HandoffInfo>? handoffs,
    List<GuardrailInfo>? guardrails,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      role: role ?? this.role,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
      activities: activities ?? this.activities,
      activitySummary: activitySummary ?? this.activitySummary,
      activitiesExpandedDefault:
          activitiesExpandedDefault ?? this.activitiesExpandedDefault,
      blueprint: blueprint ?? this.blueprint,
      isStreaming: isStreaming ?? this.isStreaming,
      attachedContext: attachedContext ?? this.attachedContext,
      modelRoute: modelRoute ?? this.modelRoute,
      commandRoute: commandRoute ?? this.commandRoute,
      tokenUsage: tokenUsage ?? this.tokenUsage,
      lanes: lanes ?? this.lanes,
      fallback: fallback ?? this.fallback,
      planApproval: planApproval ?? this.planApproval,
      approvalRequest: approvalRequest ?? this.approvalRequest,
      handoffs: handoffs ?? this.handoffs,
      guardrails: guardrails ?? this.guardrails,
    );
  }
}
