import 'package:dio/dio.dart';

import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/cancel_token_binder.dart';
import '../../../core/network/dio_failure_mapper.dart';
import '../../../core/network/json_parsing.dart';
import '../../engine/domain/agent_repository.dart';
import '../domain/orchestrator_models.dart';
import '../domain/orchestrator_repository.dart';

/// `Dio`-backed [OrchestratorRepository] for the `/api/orchestrator/*` contract.
class RemoteOrchestratorRepository implements OrchestratorRepository {
  RemoteOrchestratorRepository({required this._dio});

  final Dio _dio;

  CancelToken? _token(AgentCancellationToken? handle) =>
      bindCancelToken(handle, reason: 'Orchestrator operation stopped');

  @override
  Future<Either<Failure, ExecutionPlan>> generatePlan({
    required String projectPath,
    required String goal,
    bool autoApprove = false,
    AgentCancellationToken? cancelToken,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.orchestratorPlan,
        data: {
          ApiEndpoints.keyProjectPath: projectPath,
          ApiEndpoints.keyGoal: goal,
          ApiEndpoints.keyAutoApprove: autoApprove,
        },
        cancelToken: _token(cancelToken),
      );
      return _parsePlanResponse(response, fallbackGoal: goal);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'PLAN_CREATE'));
    }
  }

  @override
  Future<Either<Failure, List<ExecutionPlan>>> listPlans({
    String? projectPath,
    AgentCancellationToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.orchestratorPlans,
        queryParameters: {
          if (projectPath != null && projectPath.isNotEmpty)
            ApiEndpoints.keyProjectPath: projectPath,
        },
        cancelToken: _token(cancelToken),
      );
      final body = asJsonMap(response.data);
      if (response.statusCode != 200 || body == null) {
        return Left(
          ServerFailure(
            message: 'Plans returned HTTP ${response.statusCode}',
            statusCode: response.statusCode,
          ),
        );
      }
      return Right(asObjectList(body[ApiEndpoints.keyPlans], _parsePlan));
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'PLAN_LIST'));
    }
  }

  @override
  Future<Either<Failure, ExecutionPlan>> getPlan(
    String planId, {
    AgentCancellationToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.orchestratorPlanById(planId),
        cancelToken: _token(cancelToken),
      );
      return _parsePlanResponse(response, fallbackId: planId);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'PLAN_GET'));
    }
  }

  @override
  Future<Either<Failure, ExecutionPlan>> approvePlan(
    String planId, {
    required bool approved,
    AgentCancellationToken? cancelToken,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.orchestratorApprove(planId),
        data: {ApiEndpoints.keyApproved: approved},
        cancelToken: _token(cancelToken),
      );
      final body = asJsonMap(response.data);
      final planMap = asJsonMap(body?[ApiEndpoints.keyPlan]);
      if (planMap != null) return Right(_parsePlan(planMap));
      if (response.statusCode != 200) {
        return Left(
          ServerFailure(
            message: 'Plan approval returned HTTP ${response.statusCode}',
            statusCode: response.statusCode,
          ),
        );
      }
      return Right(
        ExecutionPlan(
          planId: planId,
          status: approved ? PlanStatus.running : PlanStatus.rejected,
          projectPath: '',
          goal: '',
        ),
      );
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'PLAN_APPROVE'));
    }
  }

  Either<Failure, ExecutionPlan> _parsePlanResponse(
    Response<dynamic> response, {
    String? fallbackId,
    String fallbackGoal = '',
  }) {
    final body = asJsonMap(response.data);
    if (response.statusCode != 200 || body == null) {
      return Left(
        ServerFailure(
          message: 'Plan request returned HTTP ${response.statusCode}',
          statusCode: response.statusCode,
        ),
      );
    }
    final planMap = asJsonMap(body[ApiEndpoints.keyPlan]) ?? body;
    var plan = _parsePlan(planMap);
    if (plan.planId.isEmpty && fallbackId != null) {
      plan = plan.copyWith(planId: fallbackId);
    }
    if (plan.goal.isEmpty && fallbackGoal.isNotEmpty) {
      plan = plan.copyWith(goal: fallbackGoal);
    }
    return Right(plan);
  }

  ExecutionPlan _parsePlan(Map<String, dynamic> map) {
    final waves = <PlanWave>[];
    for (final waveMap
        in asObjectList(map[ApiEndpoints.keyWaves], (m) => m)) {
      waves.add(
        PlanWave(
          wave: asInt(waveMap[ApiEndpoints.keyWave]),
          parallel: waveMap[ApiEndpoints.keyParallel] != false,
          tasks: asObjectList(waveMap[ApiEndpoints.keyTasks], (taskMap) {
            return PlanTask(
              id: asString(taskMap[ApiEndpoints.keyId]),
              role: asString(taskMap[ApiEndpoints.keyRole]),
              title: asString(taskMap[ApiEndpoints.keyTitle]),
              instructions: asString(taskMap[ApiEndpoints.keyInstructions]),
              dependsOn: asStringList(taskMap[ApiEndpoints.keyDependsOn]),
              handoffContract:
                  asString(taskMap[ApiEndpoints.keyHandoffContract]),
            );
          }),
        ),
      );
    }
    return ExecutionPlan(
      planId: asString(map[ApiEndpoints.keyPlanId]),
      status: planStatusFromString(asString(map[ApiEndpoints.keyStatus])),
      projectPath: asString(map[ApiEndpoints.keyProjectPath]),
      goal: asString(map[ApiEndpoints.keyGoal]),
      analysis: asString(map[ApiEndpoints.keyAnalysis]),
      architectureBlueprint:
          asString(map[ApiEndpoints.keyArchitectureBlueprint]),
      waves: waves,
      estimatedCostUsd: asDoubleOrNull(map[ApiEndpoints.keyEstimatedCostUsd]),
    );
  }
}

/// `Dio`-backed [ApprovalRepository] for the `/api/approvals/*` contract.
class RemoteApprovalRepository implements ApprovalRepository {
  RemoteApprovalRepository({required this._dio});

  final Dio _dio;

  CancelToken? _token(AgentCancellationToken? handle) =>
      bindCancelToken(handle, reason: 'Approval operation stopped');

  @override
  Future<Either<Failure, List<ApprovalItem>>> listPending({
    AgentCancellationToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.approvalsPending,
        cancelToken: _token(cancelToken),
      );
      final body = asJsonMap(response.data);
      if (response.statusCode != 200 || body == null) {
        return Left(
          ServerFailure(
            message: 'Approvals returned HTTP ${response.statusCode}',
            statusCode: response.statusCode,
          ),
        );
      }
      return Right(
        asObjectList(body[ApiEndpoints.keyApprovals], _parseApproval),
      );
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'APPROVAL_LIST'));
    }
  }

  @override
  Future<Either<Failure, Unit>> resolve(
    String id, {
    required bool approved,
    AgentCancellationToken? cancelToken,
  }) async {
    try {
      await _dio.post<dynamic>(
        ApiEndpoints.approvalResolve(id),
        data: {ApiEndpoints.keyApproved: approved},
        cancelToken: _token(cancelToken),
      );
      return const Right(unit);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'APPROVAL_RESOLVE'));
    }
  }

  ApprovalItem _parseApproval(Map<String, dynamic> map) {
    final id = map[ApiEndpoints.keyId] ?? map[ApiEndpoints.keyApprovalId];
    return ApprovalItem(
      id: asString(id),
      actionType: map[ApiEndpoints.keyActionType] == null
          ? 'action'
          : asString(map[ApiEndpoints.keyActionType]),
      target: asString(map[ApiEndpoints.keyTarget]),
      reason: asString(map[ApiEndpoints.keyReason]),
      createdAt: map[ApiEndpoints.keyCreatedAt] as String?,
    );
  }
}