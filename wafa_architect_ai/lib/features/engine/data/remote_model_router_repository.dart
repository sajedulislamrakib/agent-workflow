import 'package:dio/dio.dart';

import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/cancel_token_binder.dart';
import '../../../core/network/dio_failure_mapper.dart';
import '../domain/agent_repository.dart';
import '../domain/agent_role.dart';
import '../domain/model_router_repository.dart';

/// `Dio`-backed [ModelRouterRepository]. Failures surface via [Left];
/// the UI renders genuine empty/offline states instead of fake catalogs.
class RemoteModelRouterRepository implements ModelRouterRepository {
  RemoteModelRouterRepository({required this._dio});

  final Dio _dio;

  CancelToken? _bind(AgentCancellationToken? handle) =>
      bindCancelToken(handle, reason: 'Model router operation stopped');

  @override
  Future<Either<Failure, ModelCatalog>> fetchCatalog({
    AgentCancellationToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.models,
        cancelToken: _bind(cancelToken),
      );
      final body = response.data;
      final rawModels = body is List
          ? body
          : (body is Map<String, dynamic>
                ? body[ApiEndpoints.keyModels]
                : null);
      final models = <RouterModel>[];
      if (rawModels is List) {
        for (final item in rawModels) {
          if (item is Map<String, dynamic>) {
            final model = RouterModel.fromJson(item);
            if (model.id.isNotEmpty) models.add(model);
          }
        }
      }
      if (models.isEmpty) {
        return const Right(ModelCatalog(models: []));
      }
      return Right(
        ModelCatalog(
          models: models,
          activeOverrideId: _parseActiveOverride(body),
        ),
      );
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'MODELS_FETCH'));
    }
  }

  @override
  Future<Either<Failure, Unit>> selectModel(
    String? modelId, {
    AgentCancellationToken? cancelToken,
  }) async {
    try {
      await _dio.post<dynamic>(
        ApiEndpoints.modelsSelect,
        data: {ApiEndpoints.keyModelId: modelId},
        cancelToken: _bind(cancelToken),
      );
      return const Right(unit);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'MODEL_SELECT'));
    }
  }

  @override
  Future<Either<Failure, RouterModel>> registerModel(
    ModelRegistrationDraft draft, {
    AgentCancellationToken? cancelToken,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.modelsRegister,
        data: {
          ApiEndpoints.keyId: draft.id,
          ApiEndpoints.keyLabel: draft.label,
          ApiEndpoints.keyProvider: draft.provider,
          if (draft.providerId.isNotEmpty)
            ApiEndpoints.keyProviderId: draft.providerId,
          if (draft.providerName.isNotEmpty)
            ApiEndpoints.keyProviderName: draft.providerName,
          if (draft.providerType.isNotEmpty)
            ApiEndpoints.keyProviderType: draft.providerType,
          ApiEndpoints.keyModelName: draft.modelName,
          if (draft.baseURL != null && draft.baseURL!.isNotEmpty)
            ApiEndpoints.keyBaseURL: draft.baseURL,
          if (draft.apiKeyEnv != null && draft.apiKeyEnv!.isNotEmpty)
            ApiEndpoints.keyApiKeyEnv: draft.apiKeyEnv,
          if (draft.apiKey != null && draft.apiKey!.isNotEmpty)
            ApiEndpoints.keyApiKey: draft.apiKey,
          ApiEndpoints.keyTier: draft.tier,
          if (draft.reasoningEffort != null && draft.reasoningEffort != 'auto')
            ApiEndpoints.keyReasoningEffort: draft.reasoningEffort,
          ApiEndpoints.keyIsLocalOllama: draft.isLocalOllama,
        },
        cancelToken: _bind(cancelToken),
      );
      return Right(_modelFromResponse(response.data, draft));
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'MODEL_REGISTER'));
    }
  }

  @override
  Future<Either<Failure, ModelConnectionTestResult>> testModel(
    String modelId, {
    AgentCancellationToken? cancelToken,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.modelTest(modelId),
        cancelToken: _bind(cancelToken),
      );
      final body = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : const <String, dynamic>{};
      final latency = body[ApiEndpoints.keyLatencyMs];
      return Right(
        ModelConnectionTestResult(
          ok: body[ApiEndpoints.keyOk] != false && response.statusCode == 200,
          modelId:
              (body[ApiEndpoints.keyId] ??
                      body[ApiEndpoints.keyModelId] ??
                      modelId)
                  .toString(),
          latencyMs: latency is num ? latency.toInt() : null,
          message:
              (body[ApiEndpoints.keyMessage] ?? body[ApiEndpoints.keyError])
                  ?.toString(),
        ),
      );
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'MODEL_TEST'));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteModel(
    String modelId, {
    AgentCancellationToken? cancelToken,
  }) async {
    try {
      await _dio.delete<dynamic>(
        ApiEndpoints.modelById(modelId),
        cancelToken: _bind(cancelToken),
      );
      return const Right(unit);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'MODEL_DELETE'));
    }
  }

  @override
  Future<Either<Failure, List<DiscoveredModel>>> discoverProviderModels(
    ProviderDiscoveryDraft draft, {
    AgentCancellationToken? cancelToken,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.modelsDiscover,
        data: {
          ApiEndpoints.keyProviderType: draft.providerType,
          if (draft.baseUrl != null && draft.baseUrl!.isNotEmpty)
            ApiEndpoints.keyBaseURL: draft.baseUrl,
          if (draft.apiKey != null && draft.apiKey!.isNotEmpty)
            ApiEndpoints.keyApiKey: draft.apiKey,
          if (draft.apiKeyEnv != null && draft.apiKeyEnv!.isNotEmpty)
            ApiEndpoints.keyApiKeyEnv: draft.apiKeyEnv,
        },
        cancelToken: _bind(cancelToken),
      );
      final body = response.data;
      final raw = body is Map<String, dynamic>
          ? body[ApiEndpoints.keyModels]
          : (body is List ? body : null);
      final models = <DiscoveredModel>[];
      if (raw is List) {
        for (final item in raw) {
          if (item is Map<String, dynamic>) {
            final model = DiscoveredModel.fromJson(item);
            if (model.id.isNotEmpty) models.add(model);
          }
        }
      }
      return Right(models);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(
        ParseFailure(message: e.toString(), code: 'PROVIDER_DISCOVER'),
      );
    }
  }

  @override
  Future<Either<Failure, List<RouterModel>>> discoverLocalOllamaModels({
    AgentCancellationToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.modelsOllamaLocal,
        cancelToken: _bind(cancelToken),
      );
      final body = response.data;
      final raw = body is List
          ? body
          : body is Map<String, dynamic>
          ? (body[ApiEndpoints.keyModels] ?? body['ollamaModels'])
          : null;
      final models = <RouterModel>[];
      if (raw is List) {
        for (final item in raw) {
          if (item is String && item.trim().isNotEmpty) {
            models.add(_ollamaModel(item.trim()));
          } else if (item is Map<String, dynamic>) {
            final parsed = RouterModel.fromJson(item);
            if (parsed.id.isNotEmpty) {
              models.add(
                RouterModel(
                  id: parsed.id,
                  label: parsed.label,
                  modelName: parsed.modelName,
                  tier: parsed.tier.isEmpty ? 'coding' : parsed.tier,
                  provider: 'ollama',
                  isLocalOllama: true,
                  contextWindow: parsed.contextWindow,
                ),
              );
            }
          }
        }
      }
      return Right(models);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'OLLAMA_DISCOVER'));
    }
  }

  @override
  Future<Either<Failure, List<AgentRoleAssignment>>> fetchAgentRoles({
    AgentCancellationToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.agentsRoles,
        cancelToken: _bind(cancelToken),
      );
      final body = response.data;
      final rawRoles = body is List
          ? body
          : (body is Map<String, dynamic> ? body['roles'] : null);
      final roles = <AgentRoleAssignment>[];
      if (rawRoles is List) {
        for (final item in rawRoles) {
          if (item is! Map<String, dynamic>) continue;
          final roleId = (item['role'] ?? item['id'] ?? '').toString();
          final role = agentRoleFromId(roleId);
          if (role != null) {
            roles.add(AgentRoleAssignment.fromJson(item, role));
          }
        }
      }
      if (roles.isEmpty) return const Right([]);
      return Right(roles);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'ROLES_FETCH'));
    }
  }

  @override
  Future<Either<Failure, Unit>> updateAgentRole({
    required AgentRole role,
    String? modelId,
    required ReasoningEffort reasoningEffort,
    AgentCancellationToken? cancelToken,
  }) async {
    try {
      await _dio.put<dynamic>(
        ApiEndpoints.agentRole(role.name),
        data: {
          ApiEndpoints.keyModelId: modelId,
          ApiEndpoints.keyReasoningEffort: reasoningEffort.apiValue,
        },
        cancelToken: _bind(cancelToken),
      );
      return const Right(unit);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(
        ParseFailure(message: e.toString(), code: 'AGENT_ROLE_UPDATE'),
      );
    }
  }

  @override
  Future<Either<Failure, Unit>> resetAgentRoles({
    AgentCancellationToken? cancelToken,
  }) async {
    try {
      await _dio.delete<dynamic>(
        ApiEndpoints.agentRole('all'),
        cancelToken: _bind(cancelToken),
      );
      return const Right(unit);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(
        ParseFailure(message: e.toString(), code: 'AGENT_ROLES_RESET'),
      );
    }
  }

  RouterModel _modelFromResponse(Object? body, ModelRegistrationDraft draft) {
    if (body is Map<String, dynamic>) {
      final nested = body[ApiEndpoints.keyModel];
      if (nested is Map<String, dynamic>) {
        final parsed = RouterModel.fromJson(nested);
        if (parsed.id.isNotEmpty) return parsed;
      }
      final parsed = RouterModel.fromJson(body);
      if (parsed.id.isNotEmpty && body.containsKey(ApiEndpoints.keyModelName)) {
        return parsed;
      }
    }
    return draft.toRouterModel();
  }

  RouterModel _ollamaModel(String name) => RouterModel(
    id: name,
    label: name,
    modelName: name,
    tier: 'coding',
    provider: 'ollama',
    isLocalOllama: true,
  );

  String? _parseActiveOverride(Object? body) {
    if (body is! Map<String, dynamic>) return null;
    final raw = body[ApiEndpoints.keyActiveOverride];
    if (raw is String) return raw.isEmpty ? null : raw;
    if (raw is Map<String, dynamic>) {
      final id = (raw[ApiEndpoints.keyId] ?? raw[ApiEndpoints.keyModelId] ?? '')
          .toString();
      return id.isEmpty ? null : id;
    }
    return null;
  }
}
