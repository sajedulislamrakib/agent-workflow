import 'package:flutter/foundation.dart';

import '../../chat/domain/chat_models.dart';
import 'tool_activity.dart';

/// Strongly typed SSE event stream contract for Wafa Architect AI.
///
/// Mapped inside `data/` from Server-Sent Events or [MockAgentRepository]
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
