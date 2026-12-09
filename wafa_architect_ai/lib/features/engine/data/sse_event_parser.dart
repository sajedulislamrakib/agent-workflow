import 'dart:convert';

import '../../chat/domain/chat_models.dart';
import '../domain/agent_event.dart';
import '../domain/tool_activity.dart';
import 'engine_config.dart';

/// Incremental Server-Sent Events (SSE) parser translating UTF-8 byte chunks
/// from Dio `ResponseBody.stream` into strongly typed [AgentEvent] items.
class SseEventParser {
  const SseEventParser();

  Stream<AgentEvent> parseByteStream(Stream<List<int>> byteStream) async* {
    String? currentEvent;
    final dataBuffer = StringBuffer();

    final lines = utf8.decoder
        .bind(byteStream)
        .transform(const LineSplitter());

    await for (final line in lines) {
      if (line.isEmpty) {
        if (dataBuffer.isNotEmpty) {
          final rawData = dataBuffer.toString().trimRight();
          dataBuffer.clear();
          final eventName = currentEvent;
          currentEvent = null;

          if (eventName == EngineConfig.eventDone) {
            return;
          }
          final parsed = parseFrame(eventName, rawData);
          if (parsed != null) {
            yield parsed;
          }
        } else {
          currentEvent = null;
        }
        continue;
      }

      // Ignore SSE comment / heartbeat frames such as `: keep-alive`.
      if (line.startsWith(':')) continue;

      if (line.startsWith('event:')) {
        currentEvent = line.substring('event:'.length).trim();
      } else if (line.startsWith('data:')) {
        if (dataBuffer.isNotEmpty) {
          dataBuffer.writeln();
        }
        dataBuffer.write(line.substring('data:'.length).trimLeft());
      }
    }

    // Flush trailing frame if stream closed without a trailing blank line.
    if (dataBuffer.isNotEmpty && currentEvent != EngineConfig.eventDone) {
      final parsed = parseFrame(currentEvent, dataBuffer.toString().trimRight());
      if (parsed != null) {
        yield parsed;
      }
    }
  }

  AgentEvent? parseFrame(String? eventName, String rawData) {
    if (rawData.isEmpty || rawData == '[DONE]') return null;
    try {
      final decoded = jsonDecode(rawData);
      if (decoded is! Map<String, dynamic>) {
        return AgentErrorEvent(
          code: 'INVALID_FRAME',
          message: 'Expected JSON object in SSE data frame.',
          recoverable: true,
          timestamp: DateTime.now(),
        );
      }
      return mapJsonToEvent(eventName, decoded);
    } catch (e) {
      return AgentErrorEvent(
        code: 'JSON_PARSE_ERROR',
        message: 'Failed to parse SSE frame: $e',
        recoverable: true,
        timestamp: DateTime.now(),
      );
    }
  }

  AgentEvent? mapJsonToEvent(
    String? eventName,
    Map<String, dynamic> json,
  ) {
    final resolvedType = eventName ?? (json['type'] as String?);
    final ts = _parseTimestamp(json[EngineConfig.fieldTimestamp]);

    switch (resolvedType) {
      case EngineConfig.eventThinking:
        return AgentThinkingEvent(
          message: (json[EngineConfig.fieldMessage] as String?) ?? 'Thinking...',
          timestamp: ts,
        );

      case EngineConfig.eventToolStart:
        final toolRaw = json[EngineConfig.fieldTool];
        final toolMap = toolRaw is Map<String, dynamic> ? toolRaw : json;
        return AgentToolStartEvent(
          tool: _parseToolActivity(toolMap),
          timestamp: ts,
        );

      case EngineConfig.eventToolEnd:
        final statusStr =
            (json[EngineConfig.fieldStatus] as String?) ?? 'done';
        return AgentToolEndEvent(
          toolId: (json[EngineConfig.fieldToolId] as String?) ??
              (json[EngineConfig.fieldId] as String?) ??
              '',
          status:
              statusStr == 'failed' ? ToolStatus.failed : ToolStatus.done,
          durationLabel:
              (json[EngineConfig.fieldDurationLabel] as String?) ?? '',
          errorDetails: json[EngineConfig.fieldErrorDetails] as String?,
          timestamp: ts,
        );

      case EngineConfig.eventToken:
        return AgentTokenEvent(
          delta: (json[EngineConfig.fieldDelta] as String?) ?? '',
          timestamp: ts,
        );

      case EngineConfig.eventBlueprint:
        final bpRaw = json[EngineConfig.fieldBlueprint];
        final bpMap = bpRaw is Map<String, dynamic> ? bpRaw : json;
        return AgentBlueprintEvent(
          blueprint: _parseBlueprint(bpMap),
          timestamp: ts,
        );

      case EngineConfig.eventFileWritten:
        return AgentFileWrittenEvent(
          workspaceId:
              (json[EngineConfig.fieldWorkspaceId] as String?) ??
                  'ws-wafa-architect',
          path: (json[EngineConfig.fieldPath] as String?) ??
              (json[EngineConfig.fieldFilePath] as String?) ??
              '',
          content: (json[EngineConfig.fieldContent] as String?) ?? '',
          language: (json[EngineConfig.fieldLanguage] as String?) ?? 'dart',
          timestamp: ts,
        );

      case EngineConfig.eventError:
        return AgentErrorEvent(
          code: (json[EngineConfig.fieldCode] as String?) ?? 'ENGINE_ERROR',
          message: (json[EngineConfig.fieldMessage] as String?) ??
              'Unknown engine error',
          recoverable: (json[EngineConfig.fieldRecoverable] as bool?) ?? true,
          timestamp: ts,
        );

      case EngineConfig.eventDone:
        return null;

      default:
        return null;
    }
  }

  DateTime _parseTimestamp(Object? raw) {
    if (raw is int) {
      return DateTime.fromMillisecondsSinceEpoch(raw);
    }
    if (raw is String) {
      return DateTime.tryParse(raw) ?? DateTime.now();
    }
    return DateTime.now();
  }

  ToolActivity _parseToolActivity(Map<String, dynamic> map) {
    final kindName = (map[EngineConfig.fieldKind] as String?) ?? 'read';
    final kind = ToolKind.values.firstWhere(
      (k) => k.name == kindName,
      orElse: () => ToolKind.read,
    );
    final statusName = (map[EngineConfig.fieldStatus] as String?) ?? 'running';
    final status = ToolStatus.values.firstWhere(
      (s) => s.name == statusName,
      orElse: () => ToolStatus.running,
    );

    return ToolActivity(
      id: (map[EngineConfig.fieldId] as String?) ??
          (map[EngineConfig.fieldToolId] as String?) ??
          'tool-${DateTime.now().microsecondsSinceEpoch}',
      kind: kind,
      label: (map[EngineConfig.fieldLabel] as String?) ?? 'Running tool',
      status: status,
      durationLabel: map[EngineConfig.fieldDurationLabel] as String?,
      filePath: map[EngineConfig.fieldFilePath] as String?,
      workspaceId: map[EngineConfig.fieldWorkspaceId] as String?,
      errorDetails: map[EngineConfig.fieldErrorDetails] as String?,
    );
  }

  BlueprintData _parseBlueprint(Map<String, dynamic> map) {
    final statusRaw = (map[EngineConfig.fieldStatus] as String?) ?? '';
    final status = BlueprintStatus.values.firstWhere(
      (s) =>
          s.label.toLowerCase() == statusRaw.toLowerCase() ||
          s.name.toLowerCase() == statusRaw.toLowerCase(),
      orElse: () => BlueprintStatus.awaitingApproval,
    );

    final phasesRaw = map[EngineConfig.fieldPhases] as List<dynamic>? ?? const [];
    final phases = <BlueprintPhase>[
      for (final rawPhase in phasesRaw)
        if (rawPhase is Map<String, dynamic>) _parsePhase(rawPhase),
    ];

    final stackRaw = map[EngineConfig.fieldStack] as List<dynamic>? ?? const [];

    return BlueprintData(
      id: (map[EngineConfig.fieldId] as String?) ??
          'bp-${DateTime.now().millisecondsSinceEpoch}',
      projectName: (map[EngineConfig.fieldProjectName] as String?) ??
          'Architecture Blueprint',
      summary: (map[EngineConfig.fieldSummary] as String?) ?? '',
      stack: stackRaw.map((e) => e.toString()).toList(growable: false),
      status: status,
      phases: phases,
      revisionNote: map[EngineConfig.fieldRevisionNote] as String?,
    );
  }

  BlueprintPhase _parsePhase(Map<String, dynamic> map) {
    final statusRaw = (map[EngineConfig.fieldStatus] as String?) ?? 'pending';
    final status = PhaseStatus.values.firstWhere(
      (s) => s.name == statusRaw,
      orElse: () => PhaseStatus.pending,
    );
    final itemsRaw = map[EngineConfig.fieldItems] as List<dynamic>? ?? const [];

    return BlueprintPhase(
      id: (map[EngineConfig.fieldId] as String?) ?? 'phase',
      number: (map[EngineConfig.fieldNumber] as num?)?.toInt() ?? 1,
      title: (map[EngineConfig.fieldTitle] as String?) ?? 'Phase',
      fileCount: (map[EngineConfig.fieldFileCount] as num?)?.toInt() ?? 0,
      status: status,
      items: [
        for (final item in itemsRaw)
          if (item is Map<String, dynamic>)
            BlueprintPhaseItem(
              id: (item[EngineConfig.fieldId] as String?) ?? 'item',
              label: (item[EngineConfig.fieldLabel] as String?) ?? '',
              done: (item[EngineConfig.fieldDone] as bool?) ?? false,
            ),
      ],
    );
  }
}
