import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wafa_architect_ai/core/error/either.dart';
import 'package:wafa_architect_ai/core/error/failures.dart';
import 'package:wafa_architect_ai/features/chat/application/chat_controller.dart';
import 'package:wafa_architect_ai/features/chat/domain/chat_models.dart';
import 'package:wafa_architect_ai/features/engine/application/engine_controller.dart';
import 'package:wafa_architect_ai/features/engine/data/sse_event_parser.dart';
import 'package:wafa_architect_ai/features/engine/domain/agent_event.dart';
import 'package:wafa_architect_ai/features/engine/domain/agent_repository.dart';
import 'package:wafa_architect_ai/features/sessions/application/sessions_controller.dart';

import 'fakes/mock_session_repository.dart';

/// Emits the real backend direct-stream frame sequence:
/// model_routed → token deltas → fallback → terminal message → usage.
class _StubAgentRepository implements AgentRepository {
  bool? lastFastMode;
  String? lastModelId;
  AgentCancellationToken? lastToken;

  @override
  Stream<AgentEvent> sendPrompt({
    required String sessionId,
    required String message,
    required String activeProjectPath,
    String? modelId,
    bool fastMode = false,
    List<String> mentions = const [],
    List<ChatAttachment> attachments = const [],
    AgentCancellationToken? cancelToken,
  }) async* {
    lastFastMode = fastMode;
    lastModelId = modelId;
    lastToken = cancelToken;
    final now = DateTime.now();
    yield AgentModelRoutedEvent(
      id: 'local-ollama',
      label: 'Local Ollama (qwen2.5-coder:7b)',
      modelName: 'qwen2.5-coder:7b',
      tier: 'coding',
      specialistRole: 'supervisor',
      reasoningEffort: 'low',
      instantMode: true,
      timestamp: now,
    );
    yield AgentTokenEvent(delta: 'WA', timestamp: now);
    yield AgentFallbackTriggeredEvent(
      fromModel: 'phase3-down',
      toModel: 'local-ollama',
      reason: 'Connection error.',
      timestamp: now,
    );
    yield AgentTokenEvent(delta: 'FA', timestamp: now);
    // Terminal full-text frame: accumulated deltas must win (no duplication).
    yield AgentMessageEvent(markdown: 'WAFA', timestamp: now);
    yield AgentTokenUsageEvent(
      modelId: 'local-ollama',
      modelName: 'qwen2.5-coder:7b',
      inputTokens: 10,
      outputTokens: 4,
      totalTokens: 14,
      estimatedCostUsd: 0,
      timestamp: now,
    );
  }

  @override
  Future<Either<Failure, EngineStatusInfo>> checkHealth() async =>
      const Right(EngineStatusInfo(isOnline: true));

  @override
  Future<Either<Failure, Unit>> resetSession({
    required String sessionId,
    AgentCancellationToken? cancelToken,
  }) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> approveBlueprint({
    required String sessionId,
    required String blueprintId,
    AgentCancellationToken? cancelToken,
  }) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> requestBlueprintRevision({
    required String sessionId,
    required String blueprintId,
    required String feedback,
    AgentCancellationToken? cancelToken,
  }) async => const Right(unit);
}

/// Burst of token frames with no other event types interleaved.
class _BurstTokenRepository implements AgentRepository {
  static const int bursts = 30;

  @override
  Stream<AgentEvent> sendPrompt({
    required String sessionId,
    required String message,
    required String activeProjectPath,
    String? modelId,
    bool fastMode = false,
    List<String> mentions = const [],
    List<ChatAttachment> attachments = const [],
    AgentCancellationToken? cancelToken,
  }) async* {
    for (var i = 0; i < bursts; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 2));
      yield AgentTokenEvent(delta: 'x', timestamp: DateTime.now());
    }
  }

  @override
  Future<Either<Failure, EngineStatusInfo>> checkHealth() async =>
      const Right(EngineStatusInfo(isOnline: true));

  @override
  Future<Either<Failure, Unit>> resetSession({
    required String sessionId,
    AgentCancellationToken? cancelToken,
  }) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> approveBlueprint({
    required String sessionId,
    required String blueprintId,
    AgentCancellationToken? cancelToken,
  }) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> requestBlueprintRevision({
    required String sessionId,
    required String blueprintId,
    required String feedback,
    AgentCancellationToken? cancelToken,
  }) async => const Right(unit);
}

/// Endless token stream that stops as soon as its token is cancelled.
class _SlowAgentRepository implements AgentRepository {
  AgentCancellationToken? lastToken;

  @override
  Stream<AgentEvent> sendPrompt({
    required String sessionId,
    required String message,
    required String activeProjectPath,
    String? modelId,
    bool fastMode = false,
    List<String> mentions = const [],
    List<ChatAttachment> attachments = const [],
    AgentCancellationToken? cancelToken,
  }) async* {
    lastToken = cancelToken;
    while (cancelToken?.isCancelled != true) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
      if (cancelToken?.isCancelled == true) break;
      yield AgentTokenEvent(delta: 'x', timestamp: DateTime.now());
    }
  }

  @override
  Future<Either<Failure, EngineStatusInfo>> checkHealth() async =>
      const Right(EngineStatusInfo(isOnline: true));

  @override
  Future<Either<Failure, Unit>> resetSession({
    required String sessionId,
    AgentCancellationToken? cancelToken,
  }) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> approveBlueprint({
    required String sessionId,
    required String blueprintId,
    AgentCancellationToken? cancelToken,
  }) async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> requestBlueprintRevision({
    required String sessionId,
    required String blueprintId,
    required String feedback,
    AgentCancellationToken? cancelToken,
  }) async => const Right(unit);
}

ProviderContainer _containerWith(AgentRepository repo) {
  return ProviderContainer(
    overrides: [
      agentRepositoryProvider.overrideWithValue(repo),
      sessionRepositoryProvider.overrideWithValue(
        const MockSessionRepository(),
      ),
    ],
  );
}

ChatMessage _assistantMessage(ProviderContainer container) {
  final session = container.read(sessionsControllerProvider).activeSession;
  return session!.messages.lastWhere((m) => m.role == ChatRole.assistant);
}

/// Builds the sessions controller and lets its initial backend refresh
/// settle, so the refresh merge cannot discard messages appended by
/// [ChatController.sendPrompt] in the same synchronous turn.
Future<void> _settleSessions(ProviderContainer container) async {
  container.read(sessionsControllerProvider);
  await Future<void>.delayed(const Duration(milliseconds: 20));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'parser maps token frames, stops at done, ignores trailing frames',
    () async {
      final frames = [
        'data: {"type":"model_routed","data":{"id":"local-ollama","label":"Local Ollama","modelName":"qwen2.5-coder:7b","tier":"coding","specialistRole":"supervisor","reasoningEffort":"low","instantMode":true}}',
        '',
        'data: {"type":"token","data":"WA"}',
        '',
        ': keep-alive',
        'data: {"type":"chunk","data":"FA"}',
        '',
        'data: {"type":"done","data":{}}',
        '',
        'data: {"type":"token","data":"AFTER-DONE"}',
        '',
      ].join('\n');
      final events = await const SseEventParser()
          .parseByteStream(Stream.value(utf8.encode(frames)))
          .toList();

      expect(events.first, isA<AgentModelRoutedEvent>());
      expect((events.first as AgentModelRoutedEvent).instantMode, isTrue);
      final deltas = events
          .whereType<AgentTokenEvent>()
          .map((e) => e.delta)
          .join();
      expect(deltas, 'WAFA'); // chunk alias counted once, nothing after done
    },
  );

  test(
    'streamed tokens win over terminal message; fallback+usage recorded',
    () async {
      final stub = _StubAgentRepository();
      final container = _containerWith(stub);
      addTearDown(() {
        try {
          container.dispose();
        } catch (_) {}
      });

      await _settleSessions(container);
      container
          .read(chatControllerProvider.notifier)
          .sendPrompt('hello', const [], fastMode: true);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await Future<void>.delayed(Duration.zero);

      final message = _assistantMessage(container);
      expect(message.content, 'WAFA');
      expect(message.modelRoute?.instantMode, isTrue);
      expect(message.fallback?.fromModel, 'phase3-down');
      expect(message.fallback?.toModel, 'local-ollama');
      expect(message.tokenUsage?.totalTokens, 14);
      expect(stub.lastFastMode, isTrue);
    },
  );

  test('token burst coalesces into far fewer state updates', () async {
    final container = _containerWith(_BurstTokenRepository());
    addTearDown(() {
      try {
        container.dispose();
      } catch (_) {}
    });
    await _settleSessions(container);

    final seenContents = <String>{};
    final sub = container.listen(sessionsControllerProvider, (prev, next) {
      final session = next.activeSession;
      if (session == null || session.messages.isEmpty) return;
      seenContents.add(session.messages.last.content);
    });
    addTearDown(sub.close);

    container
        .read(chatControllerProvider.notifier)
        .sendPrompt('burst', const [], fastMode: true);
    await Future<void>.delayed(const Duration(milliseconds: 250));

    final message = _assistantMessage(container);
    expect(message.content, 'x' * _BurstTokenRepository.bursts);
    expect(message.isStreaming, isFalse);
    // 30 raw tokens must not produce 30 distinct rebuild states.
    expect(seenContents.length, lessThan(15), reason: '$seenContents');
  });

  test(
    'stopGeneration cancels the stream token and settles the message',
    () async {
      final stub = _SlowAgentRepository();
      final container = _containerWith(stub);
      addTearDown(() {
        try {
          container.dispose();
        } catch (_) {}
      });

      final notifier = container.read(chatControllerProvider.notifier);
      await _settleSessions(container);
      notifier.sendPrompt('count forever', const [], fastMode: true);
      await Future<void>.delayed(const Duration(milliseconds: 40));

      notifier.stopGeneration();
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(stub.lastToken?.isCancelled, isTrue);
      expect(container.read(chatControllerProvider).isStreaming, isFalse);
      final message = _assistantMessage(container);
      expect(message.isStreaming, isFalse);
      expect(message.content, contains('Generation stopped by user'));
    },
  );
}
