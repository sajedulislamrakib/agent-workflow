import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import 'agent_repository.dart';
import 'agent_role.dart';

/// Model router + specialist role contract backed by `/api/models` and
/// `/api/agents/roles`. Implementations live in `data/` so `domain/` and
/// `presentation/` never import `package:dio`.
abstract interface class ModelRouterRepository {
  /// `GET /api/models` — registered models + active override.
  Future<Either<Failure, ModelCatalog>> fetchCatalog({
    AgentCancellationToken? cancelToken,
  });

  /// `POST /api/models/select` — pin a model (or auto-route with `null`).
  Future<Either<Failure, Unit>> selectModel(
    String? modelId, {
    AgentCancellationToken? cancelToken,
  });

  /// `POST /api/models/register` — persist a custom provider/model.
  Future<Either<Failure, RouterModel>> registerModel(
    ModelRegistrationDraft draft, {
    AgentCancellationToken? cancelToken,
  });

  /// `POST /api/models/:id/test` — live ping a registered model.
  Future<Either<Failure, ModelConnectionTestResult>> testModel(
    String modelId, {
    AgentCancellationToken? cancelToken,
  });

  /// `DELETE /api/models/:id` — remove a custom model.
  Future<Either<Failure, Unit>> deleteModel(
    String modelId, {
    AgentCancellationToken? cancelToken,
  });

  /// `POST /api/models/discover` — fetch every model a provider offers.
  Future<Either<Failure, List<DiscoveredModel>>> discoverProviderModels(
    ProviderDiscoveryDraft draft, {
    AgentCancellationToken? cancelToken,
  });

  /// `GET /api/models/ollama/local` — discover locally installed Ollama models.
  Future<Either<Failure, List<RouterModel>>> discoverLocalOllamaModels({
    AgentCancellationToken? cancelToken,
  });

  /// `GET /api/agents/roles` — per-role model pins + reasoning effort.
  Future<Either<Failure, List<AgentRoleAssignment>>> fetchAgentRoles({
    AgentCancellationToken? cancelToken,
  });

  /// `PUT /api/agents/roles/:role` — update one role assignment.
  Future<Either<Failure, Unit>> updateAgentRole({
    required AgentRole role,
    String? modelId,
    required ReasoningEffort reasoningEffort,
    AgentCancellationToken? cancelToken,
  });

  /// `DELETE /api/agents/roles/all` — reset every role to auto routing.
  Future<Either<Failure, Unit>> resetAgentRoles({
    AgentCancellationToken? cancelToken,
  });
}
