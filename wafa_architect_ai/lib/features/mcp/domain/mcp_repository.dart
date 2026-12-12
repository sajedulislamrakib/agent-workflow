import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import '../../engine/domain/agent_repository.dart';
import 'mcp_models.dart';

/// Dynamic MCP server registry contract backed by `/api/mcp/servers`.
///
/// Every method returns [Either] so `data/` owns all `DioException` and JSON
/// mapping; `domain/` and `presentation/` stay free of `package:dio`.
abstract interface class McpRepository {
  /// `GET /api/mcp/servers?root=...` — servers, presets, detected stacks.
  Future<Either<Failure, McpServerCatalog>> fetchServers({
    String? projectPath,
    AgentCancellationToken? cancelToken,
  });

  /// `POST /api/mcp/servers` — add or update a custom server.
  Future<Either<Failure, Unit>> upsertServer(
    McpServerDraft draft, {
    AgentCancellationToken? cancelToken,
  });

  /// `PATCH /api/mcp/servers/:id` — enable/disable + activation mode.
  Future<Either<Failure, Unit>> setServerEnabled(
    String id, {
    required bool enabled,
    McpActivationMode? activationMode,
    AgentCancellationToken? cancelToken,
  });

  /// `POST /api/mcp/servers/:id/test` — live-test a server connection.
  Future<Either<Failure, McpTestResult>> testServer(
    String id, {
    AgentCancellationToken? cancelToken,
  });

  /// `DELETE /api/mcp/servers/:id` — remove a custom server.
  Future<Either<Failure, Unit>> removeServer(
    String id, {
    AgentCancellationToken? cancelToken,
  });
}

/// 24/7 low-cost budget guard contract backed by `/api/budget`.
abstract interface class BudgetRepository {
  /// `GET /api/budget` — current guard config & fallback chain.
  Future<Either<Failure, BudgetConfig>> fetchBudget({
    AgentCancellationToken? cancelToken,
  });

  /// `PUT /api/budget` — persist guard config & fallback chain.
  Future<Either<Failure, Unit>> saveBudget(
    BudgetConfig config, {
    AgentCancellationToken? cancelToken,
  });
}
