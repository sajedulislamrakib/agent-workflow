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
  bool wasCancelled = false;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    cancelFuture?.then((_) => wasCancelled = true);
    return handler(options);
  }
}

void main() {
  test('SseEventParser parses split SSE chunks, ignores heartbeats, and stops on done',
      () async {
    const ssePayload = ''
        ': keep-alive\n\n'
        'event: thinking\n'
        'data: {"message":"Indexing..."}\n\n'
        'event: toolStart\n'
        'data: {"tool":{"id":"t1","kind":"read","label":"Reading main.dart","status":"running"}}\n\n'
        'event: toolEnd\n'
        'data: {"toolId":"t1","status":"done","durationLabel":"0.3s"}\n\n'
        'event: token\n'
        'data: {"delta":"Hello "}\n\n'
        'event: fileWritten\n'
        'data: {"workspaceId":"ws-1","path":"lib/a.dart","content":"void main() {}","language":"dart"}\n\n'
        'event: done\n'
        'data: {"ok":true}\n\n'
        'event: token\n'
        'data: {"delta":"Should not emit"}\n\n';

    final bytes = utf8.encode(ssePayload);
    // Split at arbitrary 13-byte boundaries to verify incremental frame buffering.
    final chunkStream = Stream<List<int>>.fromIterable([
      for (var i = 0; i < bytes.length; i += 13)
        bytes.sublist(i, i + 13 > bytes.length ? bytes.length : i + 13),
    ]);

    final events = await const SseEventParser().parseByteStream(chunkStream).toList();

    expect(events.length, 5);
    expect(events[0], isA<AgentThinkingEvent>());
    expect((events[0] as AgentThinkingEvent).message, 'Indexing...');
    expect(events[1], isA<AgentToolStartEvent>());
    expect((events[1] as AgentToolStartEvent).tool.kind, ToolKind.read);
    expect(events[2], isA<AgentToolEndEvent>());
    expect((events[2] as AgentToolEndEvent).status, ToolStatus.done);
    expect(events[3], isA<AgentTokenEvent>());
    expect((events[3] as AgentTokenEvent).delta, 'Hello ');
    expect(events[4], isA<AgentFileWrittenEvent>());
    expect((events[4] as AgentFileWrittenEvent).path, 'lib/a.dart');
  });

  test('SseAgentRepository handles health, SSE stream, and DioException mapping',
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
      if (options.path == '/health') {
        return ResponseBody.fromString(
          '{"status":"ok"}',
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      }
      if (options.path == '/api/agent/stream') {
        const sse = 'event: token\ndata: {"delta":"Hi from Dio"}\n\n'
            'event: done\ndata: {}\n\n';
        return ResponseBody.fromString(
          sse,
          200,
          headers: {
            Headers.contentTypeHeader: ['text/event-stream'],
          },
        );
      }
      return ResponseBody.fromString('{}', 200);
    });

    final repo = SseAgentRepository(dio: dio);

    final okHealth = await repo.checkHealth();
    expect(okHealth.fold((_) => false, (v) => v), isTrue);

    final streamEvents = await repo
        .sendPrompt(
          sessionId: 's1',
          prompt: 'Hi',
          attachedContext: const [],
          workspaceId: 'ws-1',
          model: 'Gemini 2.5 Pro',
          stack: 'Flutter',
        )
        .toList();
    expect(streamEvents.single, isA<AgentTokenEvent>());
    expect((streamEvents.single as AgentTokenEvent).delta, 'Hi from Dio');

    final approveRes = await repo.approveBlueprint(
      sessionId: 's1',
      blueprintId: 'bp-1',
    );
    expect(approveRes.isRight, isTrue);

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

    await Future<void>.delayed(const Duration(milliseconds: 100));
    token.cancel();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await sub.cancel();

    expect(token.isCancelled, isTrue);
    expect(events, isNotEmpty);
  });
}
