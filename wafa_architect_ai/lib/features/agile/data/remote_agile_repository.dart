import 'package:dio/dio.dart';

import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/cancel_token_binder.dart';
import '../../../core/network/dio_failure_mapper.dart';
import '../../../core/network/json_parsing.dart';
import '../../engine/domain/agent_repository.dart';
import '../domain/agile_models.dart';
import '../domain/agile_repository.dart';

/// `Dio`-backed [AgileRepository] for the `/api/agile/backlog` contract.
class RemoteAgileRepository implements AgileRepository {
  RemoteAgileRepository({required this._dio});

  final Dio _dio;

  CancelToken? _token(AgentCancellationToken? handle) =>
      bindCancelToken(handle, reason: 'Backlog operation stopped');

  @override
  Future<Either<Failure, List<BacklogItem>>> listBacklog({
    String? projectPath,
    AgentCancellationToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.agileBacklog,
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
            message: 'Backlog returned HTTP ${response.statusCode}',
            statusCode: response.statusCode,
          ),
        );
      }
      return Right(
        asObjectList(body[ApiEndpoints.keyItems], _parseItem),
      );
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'BACKLOG_LIST'));
    }
  }

  @override
  Future<Either<Failure, EnqueuedBacklogItem>> enqueue({
    required String projectPath,
    required String title,
    required String requirements,
    required BacklogPriority priority,
    required BacklogExecutionMode executionMode,
    String? modelId,
    AgentCancellationToken? cancelToken,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.agileBacklog,
        data: {
          ApiEndpoints.keyProjectPath: projectPath,
          ApiEndpoints.keyTitle: title,
          ApiEndpoints.keyRequirements: requirements,
          ApiEndpoints.keyPriority: priority.apiValue,
          ApiEndpoints.keyExecutionMode: executionMode.apiValue,
          if (modelId != null && modelId.isNotEmpty)
            ApiEndpoints.keyModelId: modelId,
        },
        cancelToken: _token(cancelToken),
      );
      final body = asJsonMap(response.data);
      if (response.statusCode != 200 || body == null) {
        return Left(
          ServerFailure(
            message: 'Enqueue returned HTTP ${response.statusCode}',
            statusCode: response.statusCode,
          ),
        );
      }
      final itemMap = asJsonMap(body[ApiEndpoints.keyItem]) ?? body;
      return Right(
        EnqueuedBacklogItem(
          item: _parseItem(itemMap),
          queuePosition: asInt(body[ApiEndpoints.keyQueuePosition]),
          workerActive: asBool(body[ApiEndpoints.keyWorkerActive]),
        ),
      );
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'BACKLOG_ENQUEUE'));
    }
  }

  @override
  Future<Either<Failure, Unit>> updateItem({
    required String id,
    BacklogPriority? priority,
    String? title,
    String? requirements,
    AgentCancellationToken? cancelToken,
  }) async {
    try {
      final data = <String, dynamic>{};
      if (priority != null) data[ApiEndpoints.keyPriority] = priority.apiValue;
      if (title != null) data[ApiEndpoints.keyTitle] = title;
      if (requirements != null) data[ApiEndpoints.keyRequirements] = requirements;
      await _dio.patch<dynamic>(
        ApiEndpoints.agileBacklogItem(id),
        data: data,
        cancelToken: _token(cancelToken),
      );
      return const Right(unit);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'BACKLOG_UPDATE'));
    }
  }

  @override
  Future<Either<Failure, Unit>> removeItem(
    String id, {
    AgentCancellationToken? cancelToken,
  }) async {
    try {
      await _dio.delete<dynamic>(
        ApiEndpoints.agileBacklogItem(id),
        cancelToken: _token(cancelToken),
      );
      return const Right(unit);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'BACKLOG_REMOVE'));
    }
  }

  @override
  Future<Either<Failure, Unit>> controlQueue({
    required String projectPath,
    required bool paused,
    AgentCancellationToken? cancelToken,
  }) async {
    try {
      await _dio.post<dynamic>(
        ApiEndpoints.agileBacklogControl,
        data: {
          ApiEndpoints.keyProjectPath: projectPath,
          ApiEndpoints.keyAction: paused
              ? ApiEndpoints.backlogControlPause
              : ApiEndpoints.backlogControlResume,
        },
        cancelToken: _token(cancelToken),
      );
      return const Right(unit);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'BACKLOG_CONTROL'));
    }
  }

  BacklogItem _parseItem(Map<String, dynamic> map) => BacklogItem(
        id: asString(map[ApiEndpoints.keyId]),
        projectPath: asString(map[ApiEndpoints.keyProjectPath]),
        title: asString(map[ApiEndpoints.keyTitle]),
        requirements: asString(map[ApiEndpoints.keyRequirements]),
        priority: backlogPriorityFromString(asString(map[ApiEndpoints.keyPriority])),
        status: backlogStatusFromString(asString(map[ApiEndpoints.keyStatus])),
        executionMode:
            backlogModeFromString(asString(map[ApiEndpoints.keyExecutionMode])),
        summary: asString(map[ApiEndpoints.keySummary]),
        createdAt: asString(map[ApiEndpoints.keyCreatedAt]),
        startedAt: asString(map[ApiEndpoints.keyStartedAt]),
        completedAt: asString(map[ApiEndpoints.keyCompletedAt]),
      );
}