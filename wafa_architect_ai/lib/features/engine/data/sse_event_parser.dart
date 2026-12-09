import 'dart:convert';

import '../../../core/network/api_endpoints.dart';
import '../domain/agent_event.dart';
import '../domain/tool_activity.dart';

/// Incremental Server-Sent Events (SSE) parser translating UTF-8 byte chunks
/// from Dio `ResponseBody.stream` into strongly typed [AgentEvent] items.
///
/// Protocol: each `data:` line contains JSON `{ "type": string, "data": any }`.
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

          if (_isDoneFrame(eventName, rawData)) return;

          final parsed = parseFrame(eventName, rawData);
          if (parsed != null) {
            yield parsed;
          }
        } else {
          currentEvent = null;
        }
        continue;
      }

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

    if (dataBuffer.isNotEmpty) {
      final rawData = dataBuffer.toString().trimRight();
      if (!_isDoneFrame(currentEvent, rawData)) {
        final parsed = parseFrame(currentEvent, rawData);
        if (parsed != null) {
          yield parsed;
        }
      }
    }
  }

  bool _isDoneFrame(String? eventName, String rawData) {
    if (eventName == ApiEndpoints.sseEventDone || rawData == '[DONE]') {
      return true;
    }
    try {
      final decoded = jsonDecode(rawData);
      if (decoded is Map<String, dynamic> &&
          decoded[ApiEndpoints.sseTypeKey] == ApiEndpoints.sseEventDone) {
        return true;
      }
    } catch (_) {}
    return false;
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
    final type =
        (json[ApiEndpoints.sseTypeKey] as String?) ?? eventName ?? '';
    final payload = json[ApiEndpoints.sseDataKey];
    final now = DateTime.now();

    switch (type) {
      case ApiEndpoints.sseEventToolStart:
        final map = payload is Map<String, dynamic> ? payload : json;
        return AgentToolStartEvent(
          tool: _parseToolStart(map),
          timestamp: now,
        );

      case ApiEndpoints.sseEventToolEnd:
        final map = payload is Map<String, dynamic> ? payload : json;
        final name =
            (map[ApiEndpoints.sseToolNameKey] as String?) ?? 'unknown_tool';
        return AgentToolEndEvent(
          toolId: name,
          status: ToolStatus.done,
          durationLabel: '',
          timestamp: now,
        );

      case ApiEndpoints.sseEventMessage:
        final text = payload is String
            ? payload
            : (json[ApiEndpoints.keyMessage] as String?) ??
                payload?.toString() ??
                '';
        return AgentTokenEvent(delta: text, timestamp: now);

      case ApiEndpoints.sseEventError:
        final errorText = payload is String
            ? payload
            : (json[ApiEndpoints.keyError] as String?) ??
                payload?.toString() ??
                'Agent execution error';
        return AgentErrorEvent(
          code: 'AGENT_ERROR',
          message: errorText,
          recoverable: true,
          timestamp: now,
        );

      case ApiEndpoints.sseEventDone:
        return null;

      default:
        return null;
    }
  }

  ToolActivity _parseToolStart(Map<String, dynamic> map) {
    final name = (map[ApiEndpoints.sseToolNameKey] as String?) ?? 'tool';
    final rawArgs = map[ApiEndpoints.sseToolArgsKey];
    final args = rawArgs is Map<String, dynamic> ? rawArgs : const <String, dynamic>{};

    final kind = _mapToolKind(name);
    final label = _formatToolLabel(name, args);
    final filePath =
        (args['path'] as String?) ?? (args['filePath'] as String?);
    final workspaceId =
        (args['project'] as String?) ?? (args['workspaceId'] as String?);

    return ToolActivity(
      id: name,
      kind: kind,
      label: label,
      status: ToolStatus.running,
      filePath: filePath,
      workspaceId: workspaceId,
    );
  }

  ToolKind _mapToolKind(String name) {
    return switch (name) {
      ApiEndpoints.toolFetchPersonalCodingStyle => ToolKind.rag,
      ApiEndpoints.toolTavilySearch ||
      ApiEndpoints.toolReadWebpage =>
        ToolKind.web,
      ApiEndpoints.toolWriteProjectFile ||
      ApiEndpoints.toolDeleteWorkspaceProject =>
        ToolKind.write,
      ApiEndpoints.toolListWorkspaceProjects ||
      ApiEndpoints.toolListProjectFiles ||
      ApiEndpoints.toolReadProjectFile =>
        ToolKind.read,
      _ => ToolKind.shell,
    };
  }

  String _formatToolLabel(String name, Map<String, dynamic> args) {
    final project = args['project'] as String?;
    final path = args['path'] as String?;
    final stack = args['stack'] as String?;
    final query = args['query'] as String?;

    return switch (name) {
      ApiEndpoints.toolFetchPersonalCodingStyle => stack != null
          ? 'Searching Personal Coding Style ($stack)'
          : 'Searching Personal Coding Style',
      ApiEndpoints.toolListWorkspaceProjects => 'Listing workspace projects',
      ApiEndpoints.toolListProjectFiles => project != null
          ? 'Listing files in $project'
          : 'Listing project files',
      ApiEndpoints.toolReadProjectFile => path != null
          ? 'Reading $path'
          : 'Reading project file',
      ApiEndpoints.toolWriteProjectFile => path != null
          ? 'Writing $path'
          : 'Writing project file',
      ApiEndpoints.toolDeleteWorkspaceProject => project != null
          ? 'Deleting workspace $project'
          : 'Deleting workspace project',
      ApiEndpoints.toolTavilySearch => query != null
          ? 'Searching web: $query'
          : 'Searching web via Tavily',
      ApiEndpoints.toolReadWebpage => 'Reading external webpage',
      _ => name.replaceAll('_', ' '),
    };
  }
}
