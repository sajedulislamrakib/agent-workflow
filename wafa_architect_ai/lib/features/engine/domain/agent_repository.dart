import 'package:flutter/foundation.dart';

import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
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

/// Abstract agent engine gateway supporting both mock and Dio SSE backends.
abstract interface class AgentRepository {
  Future<Either<Failure, bool>> checkHealth();

  Stream<AgentEvent> sendPrompt({
    required String sessionId,
    required String prompt,
    required List<String> attachedContext,
    required String workspaceId,
    required String model,
    required String stack,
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
