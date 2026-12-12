import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wafa_architect_ai/core/error/failures.dart';

import 'fakes/mock_agent_repository.dart';

import 'package:wafa_architect_ai/features/chat/application/agent_event_handlers.dart';
import 'package:wafa_architect_ai/features/chat/domain/chat_models.dart';
import 'package:wafa_architect_ai/features/engine/data/sse_agent_repository.dart';
import 'package:wafa_architect_ai/features/sessions/application/sessions_controller.dart';
import 'package:wafa_architect_ai/features/engine/data/sse_event_parser.dart';
import 'package:wafa_architect_ai/features/engine/domain/agent_event.dart';
import 'package:wafa_architect_ai/features/engine/domain/agent_repository.dart';
import 'package:wafa_architect_ai/features/engine/domain/tool_activity.dart';

/// Captures a [Ref] out of a provider for tests that construct
/// [ChatTurn] directly (it reads providers via `ref.read`).
class RefHolder {
  Ref? ref;
  late final provider = Provider<void>((r) {
    ref = r;
  });
}

class _FakeHttpClientAdapter implements HttpClientAdapter {
  _FakeHttpClientAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return handler(options);
  }
}

void main() {
  test('generic tool names humanize to verb + arg, never raw JSON', () async {
    Future<String?> labelFor(String name, String argsJson) async {
      final payload =
          'data: {"type":"tool_start","data":{"name":"$name","args":$argsJson}}\n\n';
      final events = await const SseEventParser()
          .parseByteStream(
            Stream<List<int>>.fromIterable([utf8.encode(payload)]),
          )
          .toList();
      return (events.single as AgentToolStartEvent).tool.label;
    }

    // The user's screenshot: a bare `search` tool narrated with a query.
    expect(
      await labelFor(
        'search',
        '{"query":"secret marker in my attached notes"}',
      ),
      'Searching secret marker in my attached notes',
    );
    expect(
      await labelFor('read_file', '{"path":"lib/main.dart"}'),
      'Reading lib/main.dart',
    );
    expect(
      await labelFor('run_command', '{"command":"flutter test"}'),
      'Running flutter test',
    );
    expect(await labelFor('search', '{}'), 'Searching');
    expect(await labelFor('unknown_thing', '{"foo":1}'), 'Using tool');
    // Curated names keep their curated labels.
    expect(
      await labelFor(
        'write_project_file',
        '{"project":"tracker","path":"lib/main.dart"}',
      ),
      'Writing lib/main.dart',
    );
  });

  test('looksLikeToolCallJson detects narrated tool-call objects', () {
    expect(
      looksLikeToolCallJson(
        '{ "name": "search", "arguments": { "query": "secret marker in my attached notes" } }',
      ),
      isTrue,
    );
    expect(looksLikeToolCallJson('Hello {world}'), isFalse);
    expect(looksLikeToolCallJson('{"name":"x"}'), isFalse);
    expect(looksLikeToolCallJson('plain prose'), isFalse);
  });

  test(
    'ChatTurn eats a token-streamed tool-call JSON object then resumes prose',
    () async {
      // Build a turn against a real ProviderContainer with a seeded session.
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final controller = container.read(sessionsControllerProvider.notifier);
      final createdId = controller.createNewSession(title: 'json-eater');
      expect(createdId, isNotEmpty);
      controller.appendMessages(createdId, const [
        ChatMessage(
          id: 'm-json-eater',
          role: ChatRole.assistant,
          content: '',
          timestamp: '12:00',
        ),
      ]);
      const messageId = 'm-json-eater';

      // ChatTurn needs a Ref — capture one from a throwaway provider.
      final refHolder = RefHolder();
      container.read(refHolder.provider);
      final turn = ChatTurn(
        ref: refHolder.ref!,
        sessionId: createdId,
        messageId: messageId,
      );

      // Model narrates a tool call across several token deltas...
      for (final delta in [
        '{"name":',
        '"search",',
        '"arguments":{',
        '"query":"secret marker"}',
        '}',
        'Here is what I found.',
      ]) {
        turn.queueToken(delta);
      }
      await Future<void>.delayed(const Duration(milliseconds: 40));
      turn.flushTokens();

      final content = container
          .read(sessionsControllerProvider)
          .sessions
          .firstWhere((s) => s.id == createdId)
          .messages
          .last
          .content;
      expect(
        content,
        'Here is what I found.',
        reason: 'tool-call JSON must be eaten, prose survives',
      );
    },
  );

  test('SseEventParser parses backend tool_start, tool_end, message, error, and done', () async {
    const ssePayload =
        ''
        ': keep-alive\n\n'
        'data: {"type":"tool_start","data":{"name":"fetch_personal_coding_style","args":{"stack":"flutter","query":"tracker"}}}\n\n'
        'data: {"type":"tool_end","data":{"name":"fetch_personal_coding_style"}}\n\n'
        'data: {"type":"tool_start","data":{"name":"write_project_file","args":{"project":"tracker","path":"lib/main.dart"}}}\n\n'
        'data: {"type":"tool_end","data":{"name":"write_project_file"}}\n\n'
        'data: {"type":"message","data":"Scaffolded project inside workspaces/tracker."}\n\n'
        'data: {"type":"done","data":true}\n\n'
        'data: {"type":"message","data":"Should not emit after done"}\n\n';

    final bytes = utf8.encode(ssePayload);
    final chunkStream = Stream<List<int>>.fromIterable([
      for (var i = 0; i < bytes.length; i += 17)
        bytes.sublist(i, i + 17 > bytes.length ? bytes.length : i + 17),
    ]);

    final events = await const SseEventParser()
        .parseByteStream(chunkStream)
        .toList();

    expect(events.length, 5);
    expect(events[0], isA<AgentToolStartEvent>());
    final start0 = events[0] as AgentToolStartEvent;
    expect(start0.tool.id, 'fetch_personal_coding_style');
    expect(start0.tool.kind, ToolKind.rag);

    expect(events[1], isA<AgentToolEndEvent>());
    expect(
      (events[1] as AgentToolEndEvent).toolId,
      'fetch_personal_coding_style',
    );

    expect(events[2], isA<AgentToolStartEvent>());
    final start2 = events[2] as AgentToolStartEvent;
    expect(start2.tool.kind, ToolKind.write);
    expect(start2.tool.filePath, 'lib/main.dart');

    expect(events[3], isA<AgentToolEndEvent>());
    expect(events[4], isA<AgentMessageEvent>());
    expect(
      (events[4] as AgentMessageEvent).markdown,
      'Scaffolded project inside workspaces/tracker.',
    );
  });

  test('SseEventParser streams token deltas and parses routed/progress/usage/guardrail events', () async {
    const ssePayload =
        ''
        'data: {"type":"command_routed","data":{"command":"/architect","specialistRole":"architect","resolvedMentions":["lib/main.dart"],"attachmentCount":1}}\n\n'
        'data: {"type":"model_routed","data":{"id":"local-ollama","label":"Local Ollama (qwen2.5-coder:7b)","modelName":"qwen2.5-coder:7b","tier":"coding","specialistRole":"supervisor","reasoningEffort":"low","instantMode":true}}\n\n'
        'data: {"type":"token","data":"Here is "}\n\n'
        'data: {"type":"chunk","data":"the plan"}\n\n'
        'data: {"type":"delta","data":"."}\n\n'
        'data: {"type":"agent_progress","data":{"role":"backend","status":"running write_project_file..."}}\n\n'
        'data: {"type":"model_routed","data":{"id":"gemini-architect","label":"Gemini 3.8 Flash (Architect)","modelName":"gemini-3.8-flash","tier":"architect","specialistRole":"architect","reasoningEffort":"high","instantMode":false}}\n\n'
        'data: {"type":"project_changed","data":{"activeProjectPath":"/Users/me/new-app"}}\n\n'
        'data: {"type":"token_usage","data":{"modelId":"local-ollama","modelName":"qwen2.5-coder:7b","inputTokens":2450,"outputTokens":680,"totalTokens":3130,"estimatedCostUsd":0.0098}}\n\n'
        'data: {"type":"fallback_triggered","data":{"fromModel":"gemini-architect","toModel":"openrouter-coder","reason":"429 rate limit"}}\n\n'
        'data: {"type":"approval_required","data":{"approvalId":"apr-1","actionType":"risky_command","target":"rm -rf build","reason":"destructive"}}\n\n'
        'data: {"type":"plan_approval_required","data":{"planId":"plan-1","projectPath":"/Users/me/p","goal":"Build X","summary":"3 waves","waves":[{"wave":1,"parallel":true,"tasks":[{"id":"t1","role":"architect","title":"Design","instructions":"define models","dependsOn":[],"handoffContract":"architecture.md"}]}],"estimatedCostUsd":0.04}}\n\n'
        'data: {"type":"handoff_triggered","data":{"planId":"plan-1","fromTaskId":"t1","fromRole":"architect","toTaskId":"t2","toRole":"backend","contextSummary":"ctx"}}\n\n'
        'data: {"type":"guardrail_triggered","data":{"rule":"duplicate_tool_loop","detail":"repeated call"}}\n\n';

    final events = await const SseEventParser()
        .parseByteStream(
          Stream<List<int>>.fromIterable([utf8.encode(ssePayload)]),
        )
        .toList();

    final tokens = events.whereType<AgentTokenEvent>().toList();
    expect(tokens.map((e) => e.delta).join(), 'Here is the plan.');

    final routes = events.whereType<AgentModelRoutedEvent>().toList();
    expect(routes.first.instantMode, isTrue);
    expect(routes.first.modelName, 'qwen2.5-coder:7b');
    expect(routes.last.instantMode, isFalse);

    final command = events.whereType<AgentCommandRoutedEvent>().single;
    expect(command.command, '/architect');
    expect(command.resolvedMentions, ['lib/main.dart']);
    expect(command.attachmentCount, 1);

    final progress = events.whereType<AgentProgressEvent>().single;
    expect(progress.role, 'backend');

    final projectChanged = events.whereType<AgentProjectChangedEvent>().single;
    expect(projectChanged.activeProjectPath, '/Users/me/new-app');

    final usage = events.whereType<AgentTokenUsageEvent>().single;
    expect(usage.totalTokens, 3130);
    expect(usage.estimatedCostUsd, closeTo(0.0098, 1e-9));

    expect(
      events.whereType<AgentFallbackTriggeredEvent>().single.toModel,
      'openrouter-coder',
    );
    expect(
      events.whereType<AgentApprovalRequiredEvent>().single.approvalId,
      'apr-1',
    );

    final plan = events.whereType<AgentPlanApprovalRequiredEvent>().single;
    expect(plan.planId, 'plan-1');
    expect(plan.waves.single.tasks.single.role, 'architect');
    expect(plan.waves.single.tasks.single.handoffContract, 'architecture.md');

    expect(
      events.whereType<AgentHandoffTriggeredEvent>().single.toRole,
      'backend',
    );
    expect(
      events.whereType<AgentGuardrailTriggeredEvent>().single.rule,
      'duplicate_tool_loop',
    );
  });

  test(
    'SseAgentRepository hits /api/health, /api/chat/stream, and /api/reset',
    () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:3333'));
      var failNext = false;
      Object? lastChatBody;

      dio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
        if (failNext) {
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
            message: 'Connection refused',
          );
        }
        if (options.path == '/api/health') {
          return ResponseBody.fromString(
            '{"status":"online","engine":"Wafa Architect AI","port":3333}',
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }
        if (options.path == '/api/chat/stream') {
          lastChatBody = options.data;
          const sse =
              'data: {"type":"message","data":"Hi from LangGraph"}\n\n'
              'data: {"type":"done","data":true}\n\n';
          return ResponseBody.fromString(
            sse,
            200,
            headers: {
              Headers.contentTypeHeader: ['text/event-stream'],
            },
          );
        }
        if (options.path == '/api/reset') {
          return ResponseBody.fromString(
            '{"ok":true}',
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }
        return ResponseBody.fromString('{}', 404);
      });

      final repo = SseAgentRepository(dio: dio);

      final okHealth = await repo.checkHealth();
      final info = okHealth.fold((_) => null, (v) => v);
      expect(info?.isOnline, isTrue);
      expect(info?.engineName, 'Wafa Architect AI');

      final streamEvents = await repo
          .sendPrompt(
            sessionId: 'macos-session-1',
            message: 'Hi',
            activeProjectPath: '/Users/me/project',
            modelId: 'local-ollama',
            fastMode: true,
            mentions: const ['lib/main.dart'],
          )
          .toList();
      expect(streamEvents.single, isA<AgentMessageEvent>());
      expect(
        (streamEvents.single as AgentMessageEvent).markdown,
        'Hi from LangGraph',
      );

      final body = lastChatBody as Map<String, dynamic>;
      expect(body['sessionId'], 'macos-session-1');
      expect(body['activeProjectPath'], '/Users/me/project');
      expect(body['message'], 'Hi');
      expect(body['modelId'], 'local-ollama');
      expect(body['fastMode'], isTrue);
      expect(body['mentions'], ['lib/main.dart']);

      final resetRes = await repo.resetSession(sessionId: 'macos-session-1');
      expect(resetRes.isRight, isTrue);

      failNext = true;
      final offlineHealth = await repo.checkHealth();
      expect(offlineHealth.isLeft, isTrue);
      expect(offlineHealth.fold((f) => f, (_) => null), isA<NetworkFailure>());
    },
  );

  test(
    'MockAgentRepository cancels cleanly on AgentCancellationToken',
    () async {
      const repo = MockAgentRepository();
      final token = AgentCancellationToken();
      final events = <AgentEvent>[];

      final sub = repo
          .sendPrompt(
            sessionId: 's1',
            message: 'Review my code',
            activeProjectPath: '/Users/me/project',
            cancelToken: token,
          )
          .listen(events.add);

      await Future<void>.delayed(const Duration(milliseconds: 90));
      token.cancel();
      await Future<void>.delayed(const Duration(milliseconds: 40));
      await sub.cancel();

      expect(token.isCancelled, isTrue);
      expect(events, isNotEmpty);
    },
  );
}
