import 'package:flutter/foundation.dart';

import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import '../../chat/domain/chat_models.dart';
import 'agent_event.dart';

/// Pure-Dart cancellation handle bridged to Dio's `CancelToken` in `data/`.
class AgentCancellationToken {
  bool _isCancelled = false;
  final List<VoidCallback> _listeners = [];

  bool get isCancelled => _isCancelled;

  void addListener(VoidCallback listener) {
    if (_isCancelled) {
      listener();
      return;
    }
    _listeners.add(listener);
  }

  void cancel() {
    if (_isCancelled) return;
    _isCancelled = true;
    for (final listener in List<VoidCallback>.from(_listeners)) {
      listener();
    }
    _listeners.clear();
  }
}

/// Health snapshot returned by `/api/health`.
@immutable
class EngineStatusInfo {
  const EngineStatusInfo({
    required this.isOnline,
    this.engineName,
  });

  final bool isOnline;
  final String? engineName;
}

/// Abstract agent engine gateway supporting both real Dio SSE and mock backends.
abstract interface class AgentRepository {
  Future<Either<Failure, EngineStatusInfo>> checkHealth();

  Stream<AgentEvent> sendPrompt({
    required String sessionId,
    required String message,
    required String activeProjectPath,
    String? modelId,
    bool fastMode = false,
    List<String> mentions = const [],
    List<ChatAttachment> attachments = const [],
    AgentCancellationToken? cancelToken,
  });

  Future<Either<Failure, Unit>> resetSession({
    required String sessionId,
    AgentCancellationToken? cancelToken,
  });

  Future<Either<Failure, Unit>> approveBlueprint({
    required String sessionId,
    required String blueprintId,
    AgentCancellationToken? cancelToken,
  });

  Future<Either<Failure, Unit>> requestBlueprintRevision({
    required String sessionId,
    required String blueprintId,
    required String feedback,
    AgentCancellationToken? cancelToken,
  });
}
