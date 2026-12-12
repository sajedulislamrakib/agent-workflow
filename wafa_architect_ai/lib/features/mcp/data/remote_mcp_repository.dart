import 'package:dio/dio.dart';

import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/cancel_token_binder.dart';
import '../../../core/network/dio_failure_mapper.dart';
import '../../../core/network/json_parsing.dart';
import '../../engine/domain/agent_repository.dart';
import '../domain/mcp_models.dart';
import '../domain/mcp_repository.dart';

/// `Dio`-backed [McpRepository] for the `/api/mcp/servers` contract.
class RemoteMcpRepository implements McpRepository {
  RemoteMcpRepository({required this._dio});

  final Dio _dio;

  CancelToken? _token(AgentCancellationToken? handle) =>
      bindCancelToken(handle, reason: 'MCP operation stopped');

  @override
  Future<Either<Failure, McpServerCatalog>> fetchServers({
    String? projectPath,
    AgentCancellationToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.mcpServers,
        queryParameters: {
          if (projectPath != null && projectPath.isNotEmpty)
            ApiEndpoints.keyRoot: projectPath,
        },
        cancelToken: _token(cancelToken),
      );
      final body = asJsonMap(response.data);
      if (response.statusCode != 200 || body == null) {
        return Left(
          ServerFailure(
            message: 'MCP servers returned HTTP ${response.statusCode}',
            statusCode: response.statusCode,
          ),
        );
      }
      return Right(
        McpServerCatalog(
          servers: asObjectList(body[ApiEndpoints.keyServers], _parseServer),
          presets: asStringList(body[ApiEndpoints.keyPresets]),
          detectedProjectStacks:
              asStringList(body[ApiEndpoints.keyDetectedProjectStacks]),
        ),
      );
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'MCP_LIST'));
    }
  }

  @override
  Future<Either<Failure, Unit>> upsertServer(
    McpServerDraft draft, {
    AgentCancellationToken? cancelToken,
  }) async {
    try {
      await _dio.post<dynamic>(
        ApiEndpoints.mcpServers,
        data: _draftToJson(draft),
        cancelToken: _token(cancelToken),
      );
      return const Right(unit);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'MCP_UPSERT'));
    }
  }

  @override
  Future<Either<Failure, Unit>> setServerEnabled(
    String id, {
    required bool enabled,
    McpActivationMode? activationMode,
    AgentCancellationToken? cancelToken,
  }) async {
    try {
      final data = <String, dynamic>{ApiEndpoints.keyEnabled: enabled};
      if (activationMode != null) {
        data[ApiEndpoints.keyActivationMode] = activationMode.apiValue;
      }
      await _dio.patch<dynamic>(
        ApiEndpoints.mcpServerById(id),
        data: data,
        cancelToken: _token(cancelToken),
      );
      return const Right(unit);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'MCP_PATCH'));
    }
  }

  @override
  Future<Either<Failure, McpTestResult>> testServer(
    String id, {
    AgentCancellationToken? cancelToken,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.mcpServerTest(id),
        cancelToken: _token(cancelToken),
      );
      final body = asJsonMap(response.data);
      if (response.statusCode != 200 || body == null) {
        return Left(
          ServerFailure(
            message: 'MCP test returned HTTP ${response.statusCode}',
            statusCode: response.statusCode,
          ),
        );
      }
      final rawTools = body[ApiEndpoints.keyTools];
      final toolNames = <String>[];
      if (rawTools is List) {
        for (final tool in rawTools) {
          if (tool is String) {
            toolNames.add(tool);
          } else {
            final name = asJsonMap(tool)?[ApiEndpoints.sseToolNameKey];
            if (name is String) toolNames.add(name);
          }
        }
      }
      final explicitCount = asInt(body[ApiEndpoints.keyToolsCount]);
      return Right(
        McpTestResult(
          ok: asBool(body[ApiEndpoints.keyOk], defaultWhenMissing: true),
          serverId: body[ApiEndpoints.keyId] == null
              ? id
              : asString(body[ApiEndpoints.keyId]),
          transport: mcpTransportFromString(
            asString(body[ApiEndpoints.keyTransport]),
          ),
          toolsCount: explicitCount == 0 && toolNames.isNotEmpty
              ? toolNames.length
              : explicitCount,
          tools: toolNames,
        ),
      );
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'MCP_TEST'));
    }
  }

  @override
  Future<Either<Failure, Unit>> removeServer(
    String id, {
    AgentCancellationToken? cancelToken,
  }) async {
    try {
      await _dio.delete<dynamic>(
        ApiEndpoints.mcpServerById(id),
        cancelToken: _token(cancelToken),
      );
      return const Right(unit);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'MCP_REMOVE'));
    }
  }

  McpServer _parseServer(Map<String, dynamic> map) {
    final targetStacks = asStringList(map[ApiEndpoints.keyTargetStacks]);
    return McpServer(
      id: asString(map[ApiEndpoints.keyId]),
      label: asString(map[ApiEndpoints.keyLabel]),
      transport: mcpTransportFromString(
        asString(map[ApiEndpoints.keyTransport]),
      ),
      activationMode: mcpActivationFromString(
        asString(map[ApiEndpoints.keyActivationMode]),
      ),
      targetStacks: targetStacks.isEmpty ? const ['all'] : targetStacks,
      enabled: map[ApiEndpoints.keyEnabled] != false,
      matchedForProject: asBool(map[ApiEndpoints.keyMatchedForProject]),
      command: map[ApiEndpoints.keyCommand] as String?,
      args: asStringList(map[ApiEndpoints.keyArgs]),
      env: asStringMap(map[ApiEndpoints.keyEnv]),
      url: map[ApiEndpoints.keyUrl] as String?,
      headers: asStringMap(map[ApiEndpoints.keyHeaders]),
    );
  }

  Map<String, dynamic> _draftToJson(McpServerDraft draft) {
    final isStdio = draft.transport == McpTransport.stdio;
    return {
      ApiEndpoints.keyId: draft.id,
      ApiEndpoints.keyLabel: draft.label,
      ApiEndpoints.keyTransport: draft.transport.apiValue,
      ApiEndpoints.keyActivationMode: draft.activationMode.apiValue,
      ApiEndpoints.keyTargetStacks: draft.targetStacks,
      ApiEndpoints.keyEnabled: draft.enabled,
      if (isStdio && draft.command != null)
        ApiEndpoints.keyCommand: draft.command,
      if (isStdio) ApiEndpoints.keyArgs: draft.args,
      if (isStdio && draft.env.isNotEmpty) ApiEndpoints.keyEnv: draft.env,
      if (!isStdio && draft.url != null) ApiEndpoints.keyUrl: draft.url,
      if (!isStdio && draft.headers.isNotEmpty)
        ApiEndpoints.keyHeaders: draft.headers,
    };
  }
}

/// `Dio`-backed [BudgetRepository] for the `/api/budget` contract.
class RemoteBudgetRepository implements BudgetRepository {
  RemoteBudgetRepository({required this._dio});

  final Dio _dio;

  CancelToken? _token(AgentCancellationToken? handle) =>
      bindCancelToken(handle, reason: 'Budget operation stopped');

  @override
  Future<Either<Failure, BudgetConfig>> fetchBudget({
    AgentCancellationToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.budget,
        cancelToken: _token(cancelToken),
      );
      final body = asJsonMap(response.data);
      if (response.statusCode != 200 || body == null) {
        return Left(
          ServerFailure(
            message: 'Budget returned HTTP ${response.statusCode}',
            statusCode: response.statusCode,
          ),
        );
      }
      return Right(_parseBudget(body));
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'BUDGET_FETCH'));
    }
  }

  @override
  Future<Either<Failure, Unit>> saveBudget(
    BudgetConfig config, {
    AgentCancellationToken? cancelToken,
  }) async {
    try {
      await _dio.put<dynamic>(
        ApiEndpoints.budget,
        data: {
          ApiEndpoints.keyDailyBudgetUsd: config.dailyBudgetUsd,
          ApiEndpoints.keyMonthlyBudgetUsd: config.monthlyBudgetUsd,
          ApiEndpoints.keySlidingWindowMessages: config.slidingWindowMessages,
          ApiEndpoints.keyAutoDowngradeOnBudget: config.autoDowngradeOnBudget,
          ApiEndpoints.keyFallbackOrder: config.fallbackOrder,
        },
        cancelToken: _token(cancelToken),
      );
      return const Right(unit);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'BUDGET_SAVE'));
    }
  }

  BudgetConfig _parseBudget(Map<String, dynamic> body) {
    final order = asStringList(body[ApiEndpoints.keyFallbackOrder]);
    final window = asInt(
      body[ApiEndpoints.keySlidingWindowMessages],
      fallback: BudgetConfig().slidingWindowMessages,
    );
    return BudgetConfig(
      dailyBudgetUsd: asDouble(
        body[ApiEndpoints.keyDailyBudgetUsd],
        fallback: BudgetConfig().dailyBudgetUsd,
      ),
      monthlyBudgetUsd: asDouble(
        body[ApiEndpoints.keyMonthlyBudgetUsd],
        fallback: BudgetConfig().monthlyBudgetUsd,
      ),
      slidingWindowMessages:
          window == 0 ? BudgetConfig().slidingWindowMessages : window,
      autoDowngradeOnBudget:
          body[ApiEndpoints.keyAutoDowngradeOnBudget] != false,
      fallbackOrder:
          order.isEmpty ? BudgetConfig().fallbackOrder : order,
    );
  }
}