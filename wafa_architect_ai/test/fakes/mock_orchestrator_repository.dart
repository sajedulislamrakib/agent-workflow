import 'package:wafa_architect_ai/core/error/either.dart';
import 'package:wafa_architect_ai/core/error/failures.dart';
import 'package:wafa_architect_ai/features/engine/domain/agent_repository.dart';
import 'package:wafa_architect_ai/features/orchestrator/domain/orchestrator_models.dart';
import 'package:wafa_architect_ai/features/orchestrator/domain/orchestrator_repository.dart';

/// Deterministic offline-first orchestrator + approvals repository for tests
/// and mock sessions.
class MockOrchestratorRepository
    implements OrchestratorRepository, ApprovalRepository {
  MockOrchestratorRepository({
    List<ExecutionPlan>? seedPlans,
    List<ApprovalItem>? seedApprovals,
  })  : _plans = [...?seedPlans],
        _approvals = [...?seedApprovals];

  final List<ExecutionPlan> _plans;
  final List<ApprovalItem> _approvals;
  int _seq = 0;

  List<ExecutionPlan> get plans => List.unmodifiable(_plans);
  List<ApprovalItem> get approvals => List.unmodifiable(_approvals);

  @override
  Future<Either<Failure, ExecutionPlan>> generatePlan({
    required String projectPath,
    required String goal,
    bool autoApprove = false,
    AgentCancellationToken? cancelToken,
  }) async {
    _seq += 1;
    final plan = ExecutionPlan(
      planId: 'plan-$_seq',
      status: autoApprove ? PlanStatus.running : PlanStatus.awaitingApproval,
      projectPath: projectPath,
      goal: goal,
      analysis: 'Deterministic mock analysis for "$goal".',
      architectureBlueprint: 'Feature-first clean architecture, 3 waves.',
      waves: const [
        PlanWave(
          wave: 1,
          parallel: false,
          tasks: [
            PlanTask(
              id: 't1',
              role: 'architect',
              title: 'Design data & API contracts',
              instructions: 'Define models and endpoints.',
              handoffContract: 'architecture.md',
            ),
          ],
        ),
        PlanWave(
          wave: 2,
          parallel: true,
          tasks: [
            PlanTask(
              id: 't2',
              role: 'backend',
              title: 'Implement API',
              dependsOn: ['t1'],
              handoffContract: 'openapi.yaml',
            ),
            PlanTask(
              id: 't3',
              role: 'frontend',
              title: 'Build UI',
              dependsOn: ['t1'],
              handoffContract: 'ui-spec.md',
            ),
          ],
        ),
        PlanWave(
          wave: 3,
          parallel: false,
          tasks: [
            PlanTask(
              id: 't4',
              role: 'qa',
              title: 'Verify integration',
              dependsOn: ['t2', 't3'],
            ),
          ],
        ),
      ],
      estimatedCostUsd: 0.42,
    );
    _plans.insert(0, plan);
    return Right(plan);
  }

  @override
  Future<Either<Failure, List<ExecutionPlan>>> listPlans({
    String? projectPath,
    AgentCancellationToken? cancelToken,
  }) async {
    final filtered = projectPath == null || projectPath.isEmpty
        ? _plans
        : _plans.where((p) => p.projectPath == projectPath);
    return Right(List.unmodifiable(filtered.toList(growable: false)));
  }

  @override
  Future<Either<Failure, ExecutionPlan>> getPlan(
    String planId, {
    AgentCancellationToken? cancelToken,
  }) async {
    final plan = _plans.where((p) => p.planId == planId).firstOrNull;
    if (plan == null) {
      return Right(
        ExecutionPlan(
          planId: planId,
          status: PlanStatus.awaitingApproval,
          projectPath: '',
          goal: '',
        ),
      );
    }
    return Right(plan);
  }

  @override
  Future<Either<Failure, ExecutionPlan>> approvePlan(
    String planId, {
    required bool approved,
    AgentCancellationToken? cancelToken,
  }) async {
    final index = _plans.indexWhere((p) => p.planId == planId);
    if (index < 0) {
      return Right(
        ExecutionPlan(
          planId: planId,
          status: approved ? PlanStatus.running : PlanStatus.rejected,
          projectPath: '',
          goal: '',
        ),
      );
    }
    final updated = _plans[index].copyWith(
      status: approved ? PlanStatus.running : PlanStatus.rejected,
    );
    _plans[index] = updated;
    return Right(updated);
  }

  @override
  Future<Either<Failure, List<ApprovalItem>>> listPending({
    AgentCancellationToken? cancelToken,
  }) async =>
      Right(List.unmodifiable(_approvals));

  @override
  Future<Either<Failure, Unit>> resolve(
    String id, {
    required bool approved,
    AgentCancellationToken? cancelToken,
  }) async {
    _approvals.removeWhere((a) => a.id == id);
    return const Right(unit);
  }
}
