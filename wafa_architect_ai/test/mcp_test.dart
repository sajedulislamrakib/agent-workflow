import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:wafa_architect_ai/core/error/either.dart';
import 'package:wafa_architect_ai/core/error/failures.dart';
import 'package:wafa_architect_ai/core/network/api_endpoints.dart';
import 'package:wafa_architect_ai/core/theme/wafa_theme.dart';
import 'package:wafa_architect_ai/core/widgets/widgets.dart';
import 'package:wafa_architect_ai/features/chat/domain/chat_models.dart';
import 'package:wafa_architect_ai/features/chat/presentation/message_widgets.dart';
import 'package:wafa_architect_ai/features/engine/application/engine_controller.dart';
import 'fakes/mock_agent_repository.dart';
import 'package:wafa_architect_ai/features/engine/domain/agent_repository.dart';
import 'package:wafa_architect_ai/features/engine/domain/tool_activity.dart';
import 'package:wafa_architect_ai/features/mcp/application/budget_controller.dart';
import 'package:wafa_architect_ai/features/mcp/application/mcp_controller.dart';
import 'fakes/mock_mcp_repository.dart';
import 'package:wafa_architect_ai/features/mcp/data/remote_mcp_repository.dart';
import 'package:wafa_architect_ai/features/mcp/domain/mcp_models.dart';
import 'package:wafa_architect_ai/features/mcp/domain/mcp_repository.dart';
import 'package:wafa_architect_ai/features/workspace/application/workspace_controller.dart';
import 'fakes/mock_workspace_repository.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;
  RequestOptions? lastRequest;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    lastRequest = options;
    return handler(options);
  }
}

ResponseBody _json(String body, [int status = 200]) => ResponseBody.fromString(
      body,
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

/// Always-failing repository to exercise offline/error states.
class _FailingMcpRepository implements McpRepository, BudgetRepository {
  @override
  Future<Either<Failure, McpServerCatalog>> fetchServers({
    String? projectPath,
    AgentCancellationToken? cancelToken,
  }) async =>
      const Left(NetworkFailure(message: 'offline'));

  @override
  Future<Either<Failure, Unit>> upsertServer(
    McpServerDraft draft, {
    AgentCancellationToken? cancelToken,
  }) async =>
      const Left(NetworkFailure(message: 'offline'));

  @override
  Future<Either<Failure, Unit>> setServerEnabled(
    String id, {
    required bool enabled,
    McpActivationMode? activationMode,
    AgentCancellationToken? cancelToken,
  }) async =>
      const Left(NetworkFailure(message: 'offline'));

  @override
  Future<Either<Failure, McpTestResult>> testServer(
    String id, {
    AgentCancellationToken? cancelToken,
  }) async =>
      const Left(NetworkFailure(message: 'offline'));

  @override
  Future<Either<Failure, Unit>> removeServer(
    String id, {
    AgentCancellationToken? cancelToken,
  }) async =>
      const Left(NetworkFailure(message: 'offline'));

  @override
  Future<Either<Failure, BudgetConfig>> fetchBudget({
    AgentCancellationToken? cancelToken,
  }) async =>
      const Left(NetworkFailure(message: 'offline'));

  @override
  Future<Either<Failure, Unit>> saveBudget(
    BudgetConfig config, {
    AgentCancellationToken? cancelToken,
  }) async =>
      const Left(NetworkFailure(message: 'offline'));
}

void main() {
  group('RemoteMcpRepository', () {
    late Dio dio;
    late _FakeAdapter adapter;

    setUp(() {
      dio = Dio(BaseOptions(baseUrl: 'http://localhost:3333'));
      adapter = _FakeAdapter((options) async {
        switch ((options.method, options.path)) {
          case ('GET', '/api/mcp/servers'):
            return _json(
              '{"servers":['
              '{"id":"dart-flutter","label":"Official Dart & Flutter MCP","transport":"stdio","command":"dart","args":["mcp-server"],"activationMode":"auto-stack","targetStacks":["flutter"],"enabled":true,"matchedForProject":true},'
              '{"id":"figma-remote","label":"Figma Remote MCP","transport":"http","url":"https://mcp.figma.com/mcp","activationMode":"manual","targetStacks":["all"],"enabled":false,"matchedForProject":false}'
              '],"presets":["dart-flutter","figma-remote"],"detectedProjectStacks":["flutter"]}',
            );
          case ('POST', '/api/mcp/servers'):
            return _json('{"ok":true}');
          case ('PATCH', '/api/mcp/servers/dart-flutter'):
            return _json('{"ok":true}');
          case ('POST', '/api/mcp/servers/dart-flutter/test'):
            return _json(
              '{"ok":true,"serverId":"dart-flutter","transport":"stdio","toolsCount":3,"tools":[{"name":"dart_hot_reload"},{"name":"dart_widget_tree"},{"name":"pub_search"}]}',
            );
          case ('DELETE', '/api/mcp/servers/figma-remote'):
            return _json('{"ok":true}');
          case ('GET', '/api/budget'):
            return _json(
              '{"dailyBudgetUsd":1.5,"monthlyBudgetUsd":25,"slidingWindowMessages":14,"autoDowngradeOnBudget":true,"fallbackOrder":["gemini-fast","groq-fast","openrouter-coder","local-ollama"]}',
            );
          case ('PUT', '/api/budget'):
            return _json('{"ok":true}');
          default:
            return _json('{"error":"not found"}', 404);
        }
      });
      dio.httpClientAdapter = adapter;
    });

    test('fetchServers parses servers, presets, and detected stacks', () async {
      final repo = RemoteMcpRepository(dio: dio);
      final catalog =
          (await repo.fetchServers(projectPath: '/Users/me/proj'))
              .fold((_) => null, (c) => c)!;
      expect(catalog.servers, hasLength(2));
      expect(catalog.servers.first.transport, McpTransport.stdio);
      expect(catalog.servers.first.matchedForProject, isTrue);
      expect(catalog.servers.first.endpointPreview, 'dart mcp-server');
      expect(catalog.servers.last.transport.isRemote, isTrue);
      expect(catalog.servers.last.enabled, isFalse);
      expect(catalog.presets, contains('figma-remote'));
      expect(adapter.lastRequest!.queryParameters['root'], '/Users/me/proj');
    });

    test('upsertServer posts stdio command/args payload', () async {
      final repo = RemoteMcpRepository(dio: dio);
      final ok = await repo.upsertServer(
        const McpServerDraft(
          id: 'github-mcp',
          label: 'GitHub Official MCP',
          transport: McpTransport.stdio,
          activationMode: McpActivationMode.manual,
          command: 'npx',
          args: ['-y', '@modelcontextprotocol/server-github'],
        ),
      );
      expect(ok.isRight, isTrue);
      final body = adapter.lastRequest!.data as Map<String, dynamic>;
      expect(body['id'], 'github-mcp');
      expect(body['transport'], 'stdio');
      expect(body['command'], 'npx');
      expect(body['args'], ['-y', '@modelcontextprotocol/server-github']);
    });

    test('setServerEnabled PATCHes, testServer parses tools, removeServer DELETEs',
        () async {
      final repo = RemoteMcpRepository(dio: dio);
      expect(
        (await repo.setServerEnabled('dart-flutter', enabled: false)).isRight,
        isTrue,
      );
      expect(adapter.lastRequest!.method, 'PATCH');
      expect(
        (adapter.lastRequest!.data as Map<String, dynamic>)['enabled'],
        isFalse,
      );

      final test = (await repo.testServer('dart-flutter')).fold((_) => null, (t) => t)!;
      expect(test.ok, isTrue);
      expect(test.toolsCount, 3);
      expect(test.tools, contains('dart_hot_reload'));

      expect((await repo.removeServer('figma-remote')).isRight, isTrue);
      expect(adapter.lastRequest!.method, 'DELETE');
    });

    test('RemoteBudgetRepository fetches and saves the guard config', () async {
      final repo = RemoteBudgetRepository(dio: dio);
      final config = (await repo.fetchBudget()).fold((_) => null, (c) => c)!;
      expect(config.dailyBudgetUsd, 1.5);
      expect(config.slidingWindowMessages, 14);
      expect(config.fallbackOrder.last, 'local-ollama');

      expect(
        (await repo.saveBudget(config.copyWith(dailyBudgetUsd: 2.0))).isRight,
        isTrue,
      );
      expect(adapter.lastRequest!.method, 'PUT');
      expect(
        (adapter.lastRequest!.data as Map<String, dynamic>)['dailyBudgetUsd'],
        2.0,
      );
    });
  });

  test('MCP + budget helpers map api values', () {
    expect(mcpTransportFromString('http'), McpTransport.http);
    expect(mcpActivationFromString('auto-stack'), McpActivationMode.autoStack);
    expect(McpTransport.stdio.isRemote, isFalse);
    expect(const McpServerDraft(
      id: 'x',
      label: 'X',
      transport: McpTransport.http,
      activationMode: McpActivationMode.manual,
    ).transport.isRemote, isTrue);
  });

  test('McpController loads servers, toggles, tests, adds and removes', () async {
    final repo = MockMcpRepository();
    final container = ProviderContainer(
      overrides: [
        agentRepositoryProvider.overrideWithValue(const MockAgentRepository()),
        workspaceRepositoryProvider.overrideWithValue(
          const MockWorkspaceRepository(),
        ),
        mcpRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);

    container.read(mcpControllerProvider);
    await Future<void>.delayed(Duration.zero);
    var state = container.read(mcpControllerProvider);
    expect(state.hasLoaded, isTrue);
    expect(state.isOffline, isFalse);
    expect(state.servers, isNotEmpty);

    final first = state.servers.first;
    expect(await container
        .read(mcpControllerProvider.notifier)
        .setEnabled(first, enabled: false), isTrue);
    expect(repo.servers.first.enabled, isFalse);

    await container.read(mcpControllerProvider.notifier).testConnection(first);
    expect(container.read(mcpControllerProvider).lastTest?.ok, isTrue);

    expect(
      await container.read(mcpControllerProvider.notifier).addServer(
            const McpServerDraft(
              id: 'custom-mcp',
              label: 'Custom MCP',
              transport: McpTransport.http,
              activationMode: McpActivationMode.manual,
              url: 'http://127.0.0.1:9999/mcp',
            ),
          ),
      isTrue,
    );
    await Future<void>.delayed(Duration.zero);
    expect(
      container.read(mcpControllerProvider).servers.map((s) => s.id),
      contains('custom-mcp'),
    );

    final custom = container
        .read(mcpControllerProvider)
        .servers
        .firstWhere((s) => s.id == 'custom-mcp');
    expect(
      await container.read(mcpControllerProvider.notifier).removeServer(custom),
      isTrue,
    );
    await Future<void>.delayed(Duration.zero);
    expect(
      container.read(mcpControllerProvider).servers.map((s) => s.id),
      isNot(contains('custom-mcp')),
    );
  });

  test('McpController + BudgetController stay genuinely empty when offline', () async {
    final container = ProviderContainer(
      overrides: [
        agentRepositoryProvider.overrideWithValue(const MockAgentRepository()),
        workspaceRepositoryProvider.overrideWithValue(
          const MockWorkspaceRepository(),
        ),
        mcpRepositoryProvider.overrideWithValue(_FailingMcpRepository()),
        budgetRepositoryProvider.overrideWithValue(_FailingMcpRepository()),
      ],
    );
    addTearDown(container.dispose);

    container.read(mcpControllerProvider);
    container.read(budgetControllerProvider);
    await Future<void>.delayed(Duration.zero);

    final mcpState = container.read(mcpControllerProvider);
    expect(mcpState.isOffline, isTrue);
    expect(mcpState.servers, isEmpty);

    final budgetState = container.read(budgetControllerProvider);
    expect(budgetState.isOffline, isTrue);
    expect(budgetState.config.fallbackOrder, kBudgetFallbackOrderSeed);
  });

  test('BudgetController saves config and reorders the fallback chain', () async {
    final repo = MockMcpRepository();
    final container = ProviderContainer(
      overrides: [
        budgetRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);

    container.read(budgetControllerProvider);
    await Future<void>.delayed(Duration.zero);

    expect(
      await container.read(budgetControllerProvider.notifier).save(
            const BudgetConfig(dailyBudgetUsd: 3.0, monthlyBudgetUsd: 40.0),
          ),
      isTrue,
    );
    expect(repo.budget.dailyBudgetUsd, 3.0);

    expect(
      await container
          .read(budgetControllerProvider.notifier)
          .moveFallback(0, 1),
      isTrue,
    );
    expect(
      container.read(budgetControllerProvider).config.fallbackOrder.first,
      'groq-fast',
    );
  });

  testWidgets('mcp_hub_bridge tool badge renders the hub icon', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildWafaTheme(),
        home: const Scaffold(
          body: Center(
            child: WafaToolBadge(
              activity: ToolActivity(
                id: ApiEndpoints.toolMcpHubBridge,
                kind: ToolKind.shell,
                label: 'Invoking MCP hub server',
                status: ToolStatus.done,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byIcon(LucideIcons.graphHub), findsOneWidget);
  });

  testWidgets('assistant message shows the fallback pill', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildWafaTheme(),
        home: Scaffold(
          body: AssistantMessageColumn(
            message: const ChatMessage(
              id: 'm1',
              role: ChatRole.assistant,
              content: 'Hello',
              timestamp: 'now',
              fallback: FallbackInfo(
                fromModel: 'gemini-architect',
                toModel: 'openrouter-coder',
                reason: '429 rate limit',
              ),
            ),
            activeWorkspaceId: 'ws',
            onOpenFile: (_, _) {},
            onRetryTool: (_) {},
            onApproveBlueprint: (_) {},
            onRequestRevision: (_, _) {},
            onCopyPlan: (_) {},
            onToast: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Fallback • openrouter-coder'), findsOneWidget);
  });
}
