import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import '../../engine/domain/agent_repository.dart';
import 'orchestrator_models.dart';

/// Autonomous Master Orchestrator contract backed by `/api/orchestrator/*`.
///
/// Every method returns [Either] so `data/` owns all `DioException` and JSON
/// mapping; `domain/` and `presentation/` stay free of `package:dio`.
abstract interface class OrchestratorRepository {
  /// `POST /api/orchestrator/plan` — generate an execution plan (no execution
  /// happens until approved unless [autoApprove]).
  Future<Either<Failure, ExecutionPlan>> generatePlan({
    required String projectPath,
    required String goal,
    bool autoApprove = false,
    AgentCancellationToken? cancelToken,
  });

  /// `GET /api/orchestrator/plans?projectPath=...` — list plans.
  Future<Either<Failure, List<ExecutionPlan>>> listPlans({
    String? projectPath,
    AgentCancellationToken? cancelToken,
  });

  /// `GET /api/orchestrator/plans/:id` — single plan with wave progress.
  Future<Either<Failure, ExecutionPlan>> getPlan(
    String planId, {
    AgentCancellationToken? cancelToken,
  });

  /// `POST /api/orchestrator/plans/:id/approve` — approve or reject a plan.
  Future<Either<Failure, ExecutionPlan>> approvePlan(
    String planId, {
    required bool approved,
    AgentCancellationToken? cancelToken,
  });
}

/// Human-in-the-loop approval gate contract backed by `/api/approvals/*`.
abstract interface class ApprovalRepository {
  /// `GET /api/approvals/pending` — list pending approval gates.
  Future<Either<Failure, List<ApprovalItem>>> listPending({
    AgentCancellationToken? cancelToken,
  });

  /// `POST /api/approvals/:id/resolve` — approve or reject an item.
  Future<Either<Failure, Unit>> resolve(
    String id, {
    required bool approved,
    AgentCancellationToken? cancelToken,
  });
}
