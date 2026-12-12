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

    final lines = utf8.decoder.bind(byteStream).transform(const LineSplitter());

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

  AgentEvent? mapJsonToEvent(String? eventName, Map<String, dynamic> json) {
    final type = (json[ApiEndpoints.sseTypeKey] as String?) ?? eventName ?? '';
    final payload = json[ApiEndpoints.sseDataKey];
    final now = DateTime.now();

    switch (type) {
      case ApiEndpoints.sseEventToolStart:
        final map = payload is Map<String, dynamic> ? payload : json;
        return AgentToolStartEvent(tool: _parseToolStart(map), timestamp: now);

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
        return AgentMessageEvent(
          markdown:
              _stringValue(payload) ??
              (json[ApiEndpoints.keyMessage] as String?) ??
              payload?.toString() ??
              '',
          timestamp: now,
        );

      case ApiEndpoints.sseEventToken:
      case ApiEndpoints.sseEventChunk:
      case ApiEndpoints.sseEventDelta:
        return AgentTokenEvent(
          delta:
              _stringValue(payload) ??
              (json[ApiEndpoints.keyMessage] as String?) ??
              '',
          timestamp: now,
        );

      case ApiEndpoints.sseEventModelRouted:
        final map = _asMap(payload) ?? json;
        return AgentModelRoutedEvent(
          id: (map[ApiEndpoints.keyId] as String?) ?? 'auto',
          label: (map[ApiEndpoints.keyLabel] as String?) ?? 'Auto Routed Model',
          modelName: (map[ApiEndpoints.keyModelName] as String?) ?? '',
          tier: (map[ApiEndpoints.keyTier] as String?) ?? '',
          specialistRole: map[ApiEndpoints.keySpecialistRole] as String?,
          reasoningEffort: map[ApiEndpoints.keyReasoningEffort] as String?,
          instantMode: _asBool(map[ApiEndpoints.keyInstantMode]),
          timestamp: now,
        );

      case ApiEndpoints.sseEventCommandRouted:
        final map = _asMap(payload) ?? json;
        return AgentCommandRoutedEvent(
          command: (map[ApiEndpoints.keyCommand] as String?) ?? '',
          specialistRole: map[ApiEndpoints.keySpecialistRole] as String?,
          resolvedMentions: _asStringList(
            map[ApiEndpoints.keyResolvedMentions],
          ),
          attachmentCount: _asInt(map[ApiEndpoints.keyAttachmentCount]),
          timestamp: now,
        );

      case ApiEndpoints.sseEventAgentProgress:
        final map = _asMap(payload) ?? json;
        return AgentProgressEvent(
          role: (map[ApiEndpoints.keyRole] as String?) ?? 'agent',
          status: (map[ApiEndpoints.keyStatus] as String?) ?? '',
          timestamp: now,
        );

      case ApiEndpoints.sseEventProjectChanged:
        final map = _asMap(payload);
        final path =
            _stringValue(payload) ??
            (map?[ApiEndpoints.keyActiveProjectPath] as String?) ??
            (map?[ApiEndpoints.keyPath] as String?) ??
            (map?[ApiEndpoints.keyProjectPath] as String?) ??
            '';
        return AgentProjectChangedEvent(
          activeProjectPath: path,
          timestamp: now,
        );

      case ApiEndpoints.sseEventTokenUsage:
        final map = _asMap(payload) ?? json;
        return AgentTokenUsageEvent(
          modelId: map[ApiEndpoints.keyModelId] as String?,
          modelName: (map[ApiEndpoints.keyModelName] as String?) ?? '',
          inputTokens: _asInt(map[ApiEndpoints.keyInputTokens]),
          outputTokens: _asInt(map[ApiEndpoints.keyOutputTokens]),
          totalTokens: _asInt(map[ApiEndpoints.keyTotalTokens]),
          estimatedCostUsd: _asDouble(map[ApiEndpoints.keyEstimatedCostUsd]),
          timestamp: now,
        );

      case ApiEndpoints.sseEventFallbackTriggered:
        final map = _asMap(payload) ?? json;
        return AgentFallbackTriggeredEvent(
          fromModel: (map[ApiEndpoints.keyFromModel] as String?) ?? '',
          toModel: (map[ApiEndpoints.keyToModel] as String?) ?? '',
          reason: (map[ApiEndpoints.keyReason] as String?) ?? '',
          timestamp: now,
        );

      case ApiEndpoints.sseEventApprovalRequired:
        final map = _asMap(payload) ?? json;
        return AgentApprovalRequiredEvent(
          approvalId: (map[ApiEndpoints.keyApprovalId] as String?) ?? '',
          actionType: (map[ApiEndpoints.keyActionType] as String?) ?? 'action',
          target: (map[ApiEndpoints.keyTarget] as String?) ?? '',
          reason: (map[ApiEndpoints.keyReason] as String?) ?? '',
          timestamp: now,
        );

      case ApiEndpoints.sseEventPlanApprovalRequired:
        final map = _asMap(payload) ?? json;
        return AgentPlanApprovalRequiredEvent(
          planId: (map[ApiEndpoints.keyPlanId] as String?) ?? '',
          projectPath: (map[ApiEndpoints.keyProjectPath] as String?) ?? '',
          goal: (map[ApiEndpoints.keyGoal] as String?) ?? '',
          summary: (map[ApiEndpoints.keySummary] as String?) ?? '',
          waves: _parsePlanWaves(map[ApiEndpoints.keyWaves]),
          estimatedCostUsd: _asDoubleOrNull(
            map[ApiEndpoints.keyEstimatedCostUsd],
          ),
          timestamp: now,
        );

      case ApiEndpoints.sseEventHandoffTriggered:
        final map = _asMap(payload) ?? json;
        return AgentHandoffTriggeredEvent(
          planId: (map[ApiEndpoints.keyPlanId] as String?) ?? '',
          fromTaskId: (map['fromTaskId'] as String?) ?? '',
          fromRole: (map['fromRole'] as String?) ?? '',
          toTaskId: (map['toTaskId'] as String?) ?? '',
          toRole: (map['toRole'] as String?) ?? '',
          contextSummary: (map['contextSummary'] as String?) ?? '',
          timestamp: now,
        );

      case ApiEndpoints.sseEventGuardrailTriggered:
        final map = _asMap(payload) ?? json;
        return AgentGuardrailTriggeredEvent(
          rule: (map[ApiEndpoints.keyRule] as String?) ?? 'guardrail',
          detail: (map[ApiEndpoints.keyDetail] as String?) ?? '',
          timestamp: now,
        );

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

  Map<String, dynamic>? _asMap(Object? value) =>
      value is Map<String, dynamic> ? value : null;

  String? _stringValue(Object? value) => value is String ? value : null;

  bool _asBool(Object? value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) return value.toLowerCase() == 'true';
    return false;
  }

  int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  double _asDouble(Object? value) => _asDoubleOrNull(value) ?? 0.0;

  double? _asDoubleOrNull(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  List<String> _asStringList(Object? value) {
    if (value is List) return value.whereType<String>().toList(growable: false);
    return const [];
  }

  List<AgentPlanWave> _parsePlanWaves(Object? value) {
    if (value is! List) return const [];
    final waves = <AgentPlanWave>[];
    for (final rawWave in value) {
      if (rawWave is! Map<String, dynamic>) continue;
      final rawTasks = rawWave['tasks'];
      final tasks = <AgentPlanTask>[];
      if (rawTasks is List) {
        for (final rawTask in rawTasks) {
          if (rawTask is! Map<String, dynamic>) continue;
          tasks.add(
            AgentPlanTask(
              id: (rawTask['id'] as String?) ?? '',
              role: (rawTask['role'] as String?) ?? '',
              title: (rawTask['title'] as String?) ?? '',
              instructions: (rawTask['instructions'] as String?) ?? '',
              dependsOn: _asStringList(rawTask['dependsOn']),
              handoffContract: (rawTask['handoffContract'] as String?) ?? '',
            ),
          );
        }
      }
      waves.add(
        AgentPlanWave(
          wave: _asInt(rawWave['wave']),
          parallel: rawWave['parallel'] == null
              ? true
              : _asBool(rawWave['parallel']),
          tasks: tasks,
        ),
      );
    }
    return waves;
  }

  ToolActivity _parseToolStart(Map<String, dynamic> map) {
    final name = (map[ApiEndpoints.sseToolNameKey] as String?) ?? 'tool';
    final rawArgs = map[ApiEndpoints.sseToolArgsKey];
    final args = rawArgs is Map<String, dynamic>
        ? rawArgs
        : const <String, dynamic>{};

    final kind = _mapToolKind(name);
    final label = _formatToolLabel(name, args);
    final filePath = (args['path'] as String?) ?? (args['filePath'] as String?);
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
      ApiEndpoints.toolFetchPersonalCodingStyle ||
      ApiEndpoints.toolLearnAndEnrichMemory ||
      ApiEndpoints.toolProposeNextBestActions => ToolKind.rag,
      ApiEndpoints.toolTavilySearch ||
      ApiEndpoints.toolTavilyExtract ||
      ApiEndpoints.toolReadWebpage => ToolKind.web,
      ApiEndpoints.toolWriteProjectFile ||
      ApiEndpoints.toolDeleteWorkspaceProject ||
      ApiEndpoints.toolDeleteProjectItem ||
      ApiEndpoints.toolSearchAndReplace => ToolKind.write,
      ApiEndpoints.toolListWorkspaceProjects ||
      ApiEndpoints.toolListProjectFiles ||
      ApiEndpoints.toolReadProjectFile ||
      ApiEndpoints.toolGrepInProject ||
      ApiEndpoints.toolLoadOrInitProject ||
      ApiEndpoints.toolDetectBackendStack ||
      ApiEndpoints.toolInspectDataSource => ToolKind.read,
      _ => ToolKind.shell,
    };
  }

  String _formatToolLabel(String name, Map<String, dynamic> args) {
    // Generic tools (e.g. LangGraph `search`, `read_file`, `run_command`)
    // arrive with no curated branch — humanize them instead of echoing
    // the raw identifier (`search`) or, worse, the raw arguments JSON.
    final known = _curatedToolLabel(name, args);
    if (known != null) return known;
    return _humanizeGenericTool(name, args);
  }

  /// Curated verb labels for the known engine tools. Returns null for
  /// unrecognized names so [_humanizeGenericTool] can take over.
  String? _curatedToolLabel(String name, Map<String, dynamic> args) {
    final project = args['project'] as String?;
    final path = args['path'] as String?;
    final stack = args['stack'] as String?;
    final query = args['query'] as String?;

    return switch (name) {
      ApiEndpoints.toolFetchPersonalCodingStyle =>
        stack != null
            ? 'Searching Personal Coding Style ($stack)'
            : 'Searching Personal Coding Style',
      ApiEndpoints.toolListWorkspaceProjects => 'Listing workspace projects',
      ApiEndpoints.toolListProjectFiles =>
        project != null ? 'Listing files in $project' : 'Listing project files',
      ApiEndpoints.toolReadProjectFile =>
        path != null ? 'Reading $path' : 'Reading project file',
      ApiEndpoints.toolWriteProjectFile =>
        path != null ? 'Writing $path' : 'Writing project file',
      ApiEndpoints.toolDeleteWorkspaceProject =>
        project != null
            ? 'Deleting workspace $project'
            : 'Deleting workspace project',
      ApiEndpoints.toolTavilySearch =>
        query != null ? 'Searching web: $query' : 'Searching web via Tavily',
      ApiEndpoints.toolTavilyExtract => 'Extracting web page content',
      ApiEndpoints.toolReadWebpage => 'Reading external webpage',
      ApiEndpoints.toolDispatchParallelTeam =>
        'Dispatching parallel agent team',
      ApiEndpoints.toolRunSdlcPipeline => 'Running full SDLC pipeline',
      ApiEndpoints.toolAutonomousPlan => 'Planning autonomous execution',
      ApiEndpoints.toolLoadOrInitProject =>
        project != null
            ? 'Loading project $project'
            : 'Loading or initializing project',
      ApiEndpoints.toolGrepInProject =>
        query != null ? 'Searching project: $query' : 'Searching project code',
      ApiEndpoints.toolSearchAndReplace =>
        path != null ? 'Patching $path' : 'Applying surgical patch',
      ApiEndpoints.toolRunTerminalCommand => 'Running terminal command',
      ApiEndpoints.toolDetectBackendStack => 'Detecting backend stack',
      ApiEndpoints.toolInspectDataSource => 'Inspecting data source schema',
      ApiEndpoints.toolGitCreateCheckpoint => 'Creating git checkpoint',
      ApiEndpoints.toolGitInspectDiff => 'Inspecting git diff',
      ApiEndpoints.toolGitRollbackCheckpoint => 'Rolling back checkpoint',
      ApiEndpoints.toolEnqueueAgileStory => _agileStoryLabel(args),
      ApiEndpoints.toolFlutterMcpBridge => 'Bridging Dart MCP / DTD',
      ApiEndpoints.toolFlutterDevtoolsAudit => 'Running Flutter DevTools audit',
      ApiEndpoints.toolScaffoldDomainBlueprint =>
        'Scaffolding domain blueprint',
      ApiEndpoints.toolConfigureNativePermissions =>
        'Configuring native permissions',
      ApiEndpoints.toolMcpHubBridge => 'Invoking MCP hub server',
      ApiEndpoints.toolManageProjectRules => 'Managing project rules',
      ApiEndpoints.toolSyncIncrementalRag => 'Syncing incremental RAG index',
      ApiEndpoints.toolRunVisualGoldenQa => 'Running visual golden QA',
      ApiEndpoints.toolPrepareStoreRelease => 'Preparing store release',
      ApiEndpoints.toolManageGitWorktree => _worktreeToolLabel(args),
      _ => null,
    };
  }

  /// Humanizes unrecognized/generic tools (`search`, `read_file`,
  /// `run_command`, …) into a readable verb + first meaningful arg.
  /// Never echoes the raw name or raw arguments JSON.
  String _humanizeGenericTool(String name, Map<String, dynamic> args) {
    final lower = name.toLowerCase();
    final query = _firstStringArg(args, const [
      'query',
      'text',
      'pattern',
      'search',
      'term',
    ]);
    final path =
        _firstStringArg(args, const ['path', 'filePath', 'file', 'filename']) ??
        (args['projectPath'] as String?);
    final command = _firstStringArg(args, const ['command', 'cmd']);
    final url = _firstStringArg(args, const ['url', 'link']);
    final detail = query ?? path ?? command ?? url;

    final verb = _genericToolVerb(lower);
    if (detail != null && detail.isNotEmpty) {
      return '$verb $detail';
    }
    return verb;
  }

  String _genericToolVerb(String lower) {
    if (lower.contains('search') ||
        lower.contains('grep') ||
        lower.contains('find')) {
      return 'Searching';
    }
    if (lower.contains('read') ||
        lower.contains('open') ||
        lower.contains('load') ||
        lower.contains('cat')) {
      return 'Reading';
    }
    if (lower.contains('write') ||
        lower.contains('create') ||
        lower.contains('edit') ||
        lower.contains('patch')) {
      return 'Writing';
    }
    if (lower.contains('delete') || lower.contains('remove')) {
      return 'Deleting';
    }
    if (lower.contains('run') ||
        lower.contains('exec') ||
        lower.contains('shell') ||
        lower.contains('command') ||
        lower.contains('terminal')) {
      return 'Running';
    }
    if (lower.contains('list') || lower.contains('ls')) return 'Listing';
    if (lower.contains('fetch') || lower.contains('get')) return 'Fetching';
    if (lower.contains('web') ||
        lower.contains('browse') ||
        lower.contains('tavily')) {
      return 'Browsing web';
    }
    return 'Using tool';
  }

  /// First non-empty string among [keys] in [args], in order.
  String? _firstStringArg(Map<String, dynamic> args, List<String> keys) {
    for (final key in keys) {
      final value = args[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }

  String _agileStoryLabel(Map<String, dynamic> args) {
    final title =
        (args[ApiEndpoints.keyTitle] as String?) ??
        (args['story'] as String?) ??
        (args[ApiEndpoints.keyFeatureName] as String?);
    final priority = args[ApiEndpoints.keyPriority] as String?;
    final parts = [
      'Queueing story',
      if (title != null && title.isNotEmpty) title,
      if (priority != null && priority.isNotEmpty) '($priority)',
    ];
    return parts.join(' · ');
  }

  String _worktreeToolLabel(Map<String, dynamic> args) {
    final action = ((args[ApiEndpoints.keyWorktreeAction] as String?) ?? '')
        .toLowerCase();
    final branch =
        (args[ApiEndpoints.keyBranch] as String?) ??
        (args[ApiEndpoints.keyBranchName] as String?) ??
        (args[ApiEndpoints.keyFeatureName] as String?);
    final path =
        (args[ApiEndpoints.keyWorktreePath] as String?) ??
        (args['path'] as String?);
    final verb = switch (action) {
      ApiEndpoints.worktreeActionCreate => 'Creating worktree',
      ApiEndpoints.worktreeActionList => 'Listing worktrees',
      ApiEndpoints.worktreeActionMerge => 'Merging worktree',
      ApiEndpoints.worktreeActionRemove => 'Removing worktree',
      _ => 'Managing git worktree',
    };
    return [
      verb,
      if (branch != null && branch.isNotEmpty) branch,
      if (path != null && path.isNotEmpty) path,
    ].join(' · ');
  }
}
