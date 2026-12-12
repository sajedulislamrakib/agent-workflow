import 'dart:async';

import 'package:wafa_architect_ai/core/error/either.dart';
import 'package:wafa_architect_ai/core/error/failures.dart';
import 'package:wafa_architect_ai/features/chat/domain/chat_models.dart';
import 'mock_session_repository.dart';
import 'package:wafa_architect_ai/features/engine/domain/agent_event.dart';
import 'package:wafa_architect_ai/features/engine/domain/agent_repository.dart';
import 'package:wafa_architect_ai/features/engine/domain/tool_activity.dart';

/// Deterministic offline mock implementation of [AgentRepository] for tests and offline previews.
class MockAgentRepository implements AgentRepository {
  const MockAgentRepository();

  @override
  Future<Either<Failure, EngineStatusInfo>> checkHealth() async =>
      const Right(EngineStatusInfo(isOnline: true, engineName: 'Mock Engine'));

  @override
  Future<Either<Failure, Unit>> resetSession({
    required String sessionId,
    AgentCancellationToken? cancelToken,
  }) async {
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> approveBlueprint({
    required String sessionId,
    required String blueprintId,
    AgentCancellationToken? cancelToken,
  }) async {
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> requestBlueprintRevision({
    required String sessionId,
    required String blueprintId,
    required String feedback,
    AgentCancellationToken? cancelToken,
  }) async {
    return const Right(unit);
  }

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
  }) {
    final controller = StreamController<AgentEvent>();
    final timers = <Timer>[];
    var closed = false;

    void closeStream() {
      if (closed) return;
      closed = true;
      for (final t in timers) {
        t.cancel();
      }
      timers.clear();
      if (!controller.isClosed) {
        unawaited(controller.close());
      }
    }

    cancelToken?.addListener(closeStream);

    void schedule(Duration delay, void Function() fn) {
      if (closed || (cancelToken?.isCancelled ?? false)) return;
      timers.add(
        Timer(delay, () {
          if (closed || (cancelToken?.isCancelled ?? false)) return;
          fn();
        }),
      );
    }

    final wantsBlueprint =
        RegExp(r'blueprint|scaffold|phase|app', caseSensitive: false)
            .hasMatch(message);
    final baseId = 't-${DateTime.now().microsecondsSinceEpoch}';

    schedule(const Duration(milliseconds: 30), () {
      controller.add(
        AgentModelRoutedEvent(
          id: modelId ?? 'local-ollama',
          label: 'Local Ollama (qwen2.5-coder:7b)',
          modelName: 'qwen2.5-coder:7b',
          tier: 'coding',
          specialistRole: 'supervisor',
          reasoningEffort: 'low',
          instantMode: fastMode,
          timestamp: DateTime.now(),
        ),
      );
    });

    schedule(const Duration(milliseconds: 50), () {
      controller.add(
        AgentToolStartEvent(
          tool: ToolActivity(
            id: '$baseId-1',
            kind: ToolKind.rag,
            label: 'Searching Personal Coding Style (flutter)',
            status: ToolStatus.running,
          ),
          timestamp: DateTime.now(),
        ),
      );
    });

    schedule(const Duration(milliseconds: 220), () {
      controller.add(
        AgentToolEndEvent(
          toolId: '$baseId-1',
          status: ToolStatus.done,
          durationLabel: '0.2s',
          timestamp: DateTime.now(),
        ),
      );
      controller.add(
        AgentTokenEvent(
          delta: wantsBlueprint
              ? 'Prepared your 4-phase architecture blueprint.'
              : 'Reviewed your request cleanly.',
          timestamp: DateTime.now(),
        ),
      );
      controller.add(
        AgentMessageEvent(
          markdown: wantsBlueprint
              ? 'Prepared your 4-phase architecture blueprint.'
              : 'Reviewed your request cleanly.',
          timestamp: DateTime.now(),
        ),
      );
      if (wantsBlueprint) {
        controller.add(
          AgentBlueprintEvent(
            blueprint: kInitialBlueprint.copyWith(
              id: 'bp-${DateTime.now().millisecondsSinceEpoch}',
            ),
            timestamp: DateTime.now(),
          ),
        );
      }
      closeStream();
    });

    controller.onCancel = closeStream;
    return controller.stream;
  }
}
