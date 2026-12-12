import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import '../../engine/domain/agent_repository.dart';
import 'agile_models.dart';

/// Agile sprint backlog contract backed by `/api/agile/backlog`.
///
/// Every method returns [Either] so `data/` owns all `DioException` and JSON
/// mapping; `domain/` and `presentation/` stay free of `package:dio`.
/// Enqueueing and control actions accept a pure-Dart [AgentCancellationToken]
/// bridged to Dio's `CancelToken` inside `data/`.
abstract interface class AgileRepository {
  /// `GET /api/agile/backlog?projectPath=...` — list queue items (project or all).
  Future<Either<Failure, List<BacklogItem>>> listBacklog({
    String? projectPath,
    AgentCancellationToken? cancelToken,
  });

  /// `POST /api/agile/backlog` — enqueue a new feature/story.
  Future<Either<Failure, EnqueuedBacklogItem>> enqueue({
    required String projectPath,
    required String title,
    required String requirements,
    required BacklogPriority priority,
    required BacklogExecutionMode executionMode,
    String? modelId,
    AgentCancellationToken? cancelToken,
  });

  /// `PATCH /api/agile/backlog/:id` — reorder / edit a queued item.
  Future<Either<Failure, Unit>> updateItem({
    required String id,
    BacklogPriority? priority,
    String? title,
    String? requirements,
    AgentCancellationToken? cancelToken,
  });

  /// `DELETE /api/agile/backlog/:id` — remove a queued (not started) item.
  Future<Either<Failure, Unit>> removeItem(
    String id, {
    AgentCancellationToken? cancelToken,
  });

  /// `POST /api/agile/backlog/control` — pause / resume the project worker.
  Future<Either<Failure, Unit>> controlQueue({
    required String projectPath,
    required bool paused,
    AgentCancellationToken? cancelToken,
  });
}
