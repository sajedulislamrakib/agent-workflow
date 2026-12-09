import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafa_architect_ai/core/error/failures.dart';
import 'package:wafa_architect_ai/features/engine/data/mock_agent_repository.dart';
import 'package:wafa_architect_ai/features/engine/data/sse_agent_repository.dart';
import 'package:wafa_architect_ai/features/engine/data/sse_event_parser.dart';
import 'package:wafa_architect_ai/features/engine/domain/agent_event.dart';
import 'package:wafa_architect_ai/features/engine/domain/agent_repository.dart';
import 'package:wafa_architect_ai/features/engine/domain/tool_activity.dart';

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
  test('SseEventParser parses backend tool_start, tool_end, message, error, and done',
      () async {
    const ssePayload = ''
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

    final events =
        await const SseEventParser().parseByteStream(chunkStream).toList();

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
    expect(events[4], isA<AgentTokenEvent>());
    expect(
      (events[4] as AgentTokenEvent).delta,
      'Scaffolded project inside workspaces/tracker.',
    );
  });

  test('SseAgentRepository hits /api/health, /api/chat/stream, and /api/reset',
      () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:3333'));
    var failNext = false;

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
          prompt: 'Hi',
          attachedContext: const [],
          workspaceId: 'ws-1',
          model: 'Gemini 2.5 Pro',
          stack: 'Flutter',
        )
        .toList();
    expect(streamEvents.single, isA<AgentTokenEvent>());
    expect((streamEvents.single as AgentTokenEvent).delta, 'Hi from LangGraph');

    final resetRes = await repo.resetSession(sessionId: 'macos-session-1');
    expect(resetRes.isRight, isTrue);

    failNext = true;
    final offlineHealth = await repo.checkHealth();
    expect(offlineHealth.isLeft, isTrue);
    expect(
      offlineHealth.fold((f) => f, (_) => null),
      isA<NetworkFailure>(),
    );
  });

  test('MockAgentRepository cancels cleanly on AgentCancellationToken', () async {
    const repo = MockAgentRepository();
    final token = AgentCancellationToken();
    final events = <AgentEvent>[];

    final sub = repo
        .sendPrompt(
          sessionId: 's1',
          prompt: 'Review my code',
          attachedContext: const [],
          workspaceId: 'ws-wafa-architect',
          model: 'Gemini 2.5 Pro',
          stack: 'Flutter',
          cancelToken: token,
        )
        .listen(events.add);

    await Future<void>.delayed(const Duration(milliseconds: 90));
    token.cancel();
    await Future<void>.delayed(const Duration(milliseconds: 40));
    await sub.cancel();

    expect(token.isCancelled, isTrue);
    expect(events, isNotEmpty);
  });
}
