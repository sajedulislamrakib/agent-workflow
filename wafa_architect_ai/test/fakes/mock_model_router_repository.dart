import 'package:wafa_architect_ai/core/error/either.dart';
import 'package:wafa_architect_ai/core/error/failures.dart';
import 'package:wafa_architect_ai/features/engine/domain/agent_repository.dart';
import 'package:wafa_architect_ai/features/engine/domain/agent_role.dart';
import 'package:wafa_architect_ai/features/engine/domain/model_router_repository.dart';

/// Deterministic offline-first router repository for tests and mock sessions.

const List<RouterModel> kFallbackRouterModels = [
  RouterModel(
    id: kLocalOllamaModelId,
    label: 'Local Ollama (qwen2.5-coder:7b)',
    modelName: 'qwen2.5-coder:7b',
    tier: 'coding',
    provider: 'ollama',
    isLocalOllama: true,
    contextWindow: 32768,
  ),
  RouterModel(
    id: 'gemini-fast',
    label: 'Gemini 3.8 Flash (Fast)',
    modelName: 'gemini-3.8-flash',
    tier: 'fast',
    provider: 'google',
  ),
  RouterModel(
    id: 'openrouter-coder',
    label: 'OpenRouter Claude Sonnet 4',
    modelName: 'anthropic/claude-sonnet-4',
    tier: 'coding',
    provider: 'openrouter',
  ),
];

const List<DiscoveredModel> kFallbackDiscoveredModels = [
  DiscoveredModel(id: 'stub-fast-1', label: 'stub-fast-1'),
  DiscoveredModel(id: 'stub-smart-1', label: 'stub-smart-1', contextLength: 128000),
];

final List<AgentRoleAssignment> kFallbackAgentRoles = [
  for (final role in AgentRole.values)
    AgentRoleAssignment(
      role: role,
      title: role.label,
      pinnedModelId: kLocalOllamaModelId,
    ),
];

class MockModelRouterRepository implements ModelRouterRepository {
  MockModelRouterRepository({
    List<RouterModel>? seedModels,
    List<AgentRoleAssignment>? seedRoles,
    List<DiscoveredModel>? seedDiscoveredModels,
  })  : _models = [...(seedModels ?? kFallbackRouterModels)],
        _roles = [...(seedRoles ?? kFallbackAgentRoles)],
        _discoveredModels =
            seedDiscoveredModels ?? kFallbackDiscoveredModels;

  final List<RouterModel> _models;
  final List<AgentRoleAssignment> _roles;
  final List<DiscoveredModel> _discoveredModels;

  /// Last discovery draft passed to [discoverProviderModels] (test probe).
  ProviderDiscoveryDraft? lastDiscoveryDraft;
  String? _activeOverrideId = kLocalOllamaModelId;

  List<RouterModel> get models => List.unmodifiable(_models);
  List<AgentRoleAssignment> get roles => List.unmodifiable(_roles);

  @override
  Future<Either<Failure, ModelCatalog>> fetchCatalog({
    AgentCancellationToken? cancelToken,
  }) async =>
      Right(
        ModelCatalog(
          models: List.unmodifiable(_models),
          activeOverrideId: _activeOverrideId,
        ),
      );

  @override
  Future<Either<Failure, Unit>> selectModel(
    String? modelId, {
    AgentCancellationToken? cancelToken,
  }) async {
    _activeOverrideId = modelId;
    return const Right(unit);
  }

  @override
  Future<Either<Failure, RouterModel>> registerModel(
    ModelRegistrationDraft draft, {
    AgentCancellationToken? cancelToken,
  }) async {
    final model = draft.toRouterModel();
    final index = _models.indexWhere((m) => m.id == model.id);
    if (index >= 0) {
      _models[index] = model;
    } else {
      _models.add(model);
    }
    return Right(model);
  }

  @override
  Future<Either<Failure, ModelConnectionTestResult>> testModel(
    String modelId, {
    AgentCancellationToken? cancelToken,
  }) async {
    final exists = _models.any((m) => m.id == modelId);
    return Right(
      ModelConnectionTestResult(
        ok: exists,
        modelId: modelId,
        latencyMs: exists ? 12 : null,
        message: exists ? 'Connected' : 'Model not registered',
      ),
    );
  }

  @override
  Future<Either<Failure, Unit>> deleteModel(
    String modelId, {
    AgentCancellationToken? cancelToken,
  }) async {
    _models.removeWhere((m) => m.id == modelId);
    if (_activeOverrideId == modelId) {
      _activeOverrideId = _models.isEmpty ? null : _models.first.id;
    }
    return const Right(unit);
  }

  @override
  Future<Either<Failure, List<DiscoveredModel>>> discoverProviderModels(
    ProviderDiscoveryDraft draft, {
    AgentCancellationToken? cancelToken,
  }) async {
    lastDiscoveryDraft = draft;
    return Right(List.unmodifiable(_discoveredModels));
  }

  @override
  Future<Either<Failure, List<RouterModel>>> discoverLocalOllamaModels({
    AgentCancellationToken? cancelToken,
  }) async {
    final local = _models.where((m) => m.isLocalOllama).toList();
    if (local.isNotEmpty) return Right(List.unmodifiable(local));
    return const Right([
      RouterModel(
        id: 'qwen2.5-coder:7b',
        label: 'qwen2.5-coder:7b',
        modelName: 'qwen2.5-coder:7b',
        tier: 'coding',
        provider: 'ollama',
        isLocalOllama: true,
      ),
      RouterModel(
        id: 'llama3.2:latest',
        label: 'llama3.2:latest',
        modelName: 'llama3.2:latest',
        tier: 'coding',
        provider: 'ollama',
        isLocalOllama: true,
      ),
    ]);
  }

  @override
  Future<Either<Failure, List<AgentRoleAssignment>>> fetchAgentRoles({
    AgentCancellationToken? cancelToken,
  }) async =>
      Right(List.unmodifiable(_roles));

  @override
  Future<Either<Failure, Unit>> updateAgentRole({
    required AgentRole role,
    String? modelId,
    required ReasoningEffort reasoningEffort,
    AgentCancellationToken? cancelToken,
  }) async {
    final index = _roles.indexWhere((r) => r.role == role);
    if (index >= 0) {
      final current = _roles[index];
      _roles[index] = AgentRoleAssignment(
        role: current.role,
        title: current.title,
        pinnedModelId: modelId,
        reasoningEffort: reasoningEffort,
        effectiveModelId: current.effectiveModelId,
        effectiveModelName: current.effectiveModelName,
      );
    }
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> resetAgentRoles({
    AgentCancellationToken? cancelToken,
  }) async {
    for (var i = 0; i < _roles.length; i++) {
      final current = _roles[i];
      _roles[i] = AgentRoleAssignment(
        role: current.role,
        title: current.title,
        reasoningEffort: ReasoningEffort.auto,
        effectiveModelId: current.effectiveModelId,
        effectiveModelName: current.effectiveModelName,
      );
    }
    return const Right(unit);
  }
}
