import 'package:wafa_architect_ai/core/error/either.dart';
import 'package:wafa_architect_ai/core/error/failures.dart';
import 'package:wafa_architect_ai/features/engine/domain/agent_repository.dart';
import 'package:wafa_architect_ai/features/mcp/domain/mcp_models.dart';
import 'package:wafa_architect_ai/features/mcp/domain/mcp_repository.dart';

/// Deterministic offline-first MCP + budget repository for tests and mock
/// sessions.

const BudgetConfig kDefaultBudgetConfig = BudgetConfig();

const List<McpServer> kFallbackMcpServers = [
  McpServer(
    id: 'dart-flutter',
    label: 'Official Dart & Flutter MCP',
    transport: McpTransport.stdio,
    activationMode: McpActivationMode.autoStack,
    targetStacks: ['flutter'],
    command: 'dart',
    args: ['mcp-server'],
    matchedForProject: true,
  ),
  McpServer(
    id: 'figma-remote',
    label: 'Figma Remote MCP',
    transport: McpTransport.http,
    activationMode: McpActivationMode.manual,
    url: 'https://mcp.figma.com/mcp',
  ),
];

const List<String> kMcpPresetIds = [
  'dart-flutter',
  'next-devtools',
  'react-devtools',
  'react-native-devtools',
  'figma-remote',
  'figma-desktop',
  'github-mcp',
  'context7-docs',
];

class MockMcpRepository implements McpRepository, BudgetRepository {
  MockMcpRepository({List<McpServer>? seed, BudgetConfig? budget})
      : _servers = [...(seed ?? kFallbackMcpServers)],
        _budget = budget ?? kDefaultBudgetConfig;

  final List<McpServer> _servers;
  BudgetConfig _budget;

  List<McpServer> get servers => List.unmodifiable(_servers);
  BudgetConfig get budget => _budget;

  @override
  Future<Either<Failure, McpServerCatalog>> fetchServers({
    String? projectPath,
    AgentCancellationToken? cancelToken,
  }) async =>
      Right(
        McpServerCatalog(
          servers: List.unmodifiable(_servers),
          presets: kMcpPresetIds,
          detectedProjectStacks: const ['flutter'],
        ),
      );

  @override
  Future<Either<Failure, Unit>> upsertServer(
    McpServerDraft draft, {
    AgentCancellationToken? cancelToken,
  }) async {
    final server = McpServer(
      id: draft.id,
      label: draft.label,
      transport: draft.transport,
      activationMode: draft.activationMode,
      targetStacks: draft.targetStacks,
      enabled: draft.enabled,
      command: draft.command,
      args: draft.args,
      env: draft.env,
      url: draft.url,
      headers: draft.headers,
    );
    final index = _servers.indexWhere((s) => s.id == server.id);
    if (index >= 0) {
      _servers[index] = server;
    } else {
      _servers.add(server);
    }
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> setServerEnabled(
    String id, {
    required bool enabled,
    McpActivationMode? activationMode,
    AgentCancellationToken? cancelToken,
  }) async {
    final index = _servers.indexWhere((s) => s.id == id);
    if (index >= 0) {
      _servers[index] = _servers[index].copyWith(
        enabled: enabled,
        activationMode: activationMode,
      );
    }
    return const Right(unit);
  }

  @override
  Future<Either<Failure, McpTestResult>> testServer(
    String id, {
    AgentCancellationToken? cancelToken,
  }) async {
    final server = _servers.where((s) => s.id == id).firstOrNull;
    if (server == null) {
      return Right(
        McpTestResult(
          ok: false,
          serverId: id,
          transport: McpTransport.stdio,
          toolsCount: 0,
        ),
      );
    }
    const tools = ['dart_hot_reload', 'dart_widget_tree', 'pub_search'];
    return Right(
      McpTestResult(
        ok: true,
        serverId: id,
        transport: server.transport,
        toolsCount: tools.length,
        tools: tools,
      ),
    );
  }

  @override
  Future<Either<Failure, Unit>> removeServer(
    String id, {
    AgentCancellationToken? cancelToken,
  }) async {
    _servers.removeWhere((s) => s.id == id);
    return const Right(unit);
  }

  @override
  Future<Either<Failure, BudgetConfig>> fetchBudget({
    AgentCancellationToken? cancelToken,
  }) async =>
      Right(_budget);

  @override
  Future<Either<Failure, Unit>> saveBudget(
    BudgetConfig config, {
    AgentCancellationToken? cancelToken,
  }) async {
    _budget = config;
    return const Right(unit);
  }
}
