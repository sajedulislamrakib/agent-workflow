import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafa_architect_ai/core/theme/wafa_theme.dart';
import 'package:wafa_architect_ai/core/widgets/wafa_modal_shell.dart';
import 'package:wafa_architect_ai/features/agile/application/backlog_controller.dart';
import 'fakes/mock_agile_repository.dart';
import 'package:wafa_architect_ai/features/engine/application/engine_controller.dart';
import 'package:wafa_architect_ai/features/engine/application/model_router_controller.dart';
import 'fakes/mock_agent_repository.dart';
import 'fakes/mock_model_router_repository.dart';
import 'package:wafa_architect_ai/features/engine/data/remote_model_router_repository.dart';
import 'package:wafa_architect_ai/features/engine/domain/agent_role.dart';
import 'package:wafa_architect_ai/features/mcp/application/mcp_controller.dart';
import 'fakes/mock_mcp_repository.dart';
import 'package:wafa_architect_ai/features/orchestrator/application/orchestrator_controller.dart';
import 'fakes/mock_orchestrator_repository.dart';
import 'package:wafa_architect_ai/features/sessions/application/sessions_controller.dart';
import 'fakes/mock_session_repository.dart';
import 'package:wafa_architect_ai/features/settings_tools/application/settings_tools_providers.dart';
import 'fakes/mock_settings_tools_repository.dart';
import 'package:wafa_architect_ai/features/settings_tools/data/remote_settings_tools_repository.dart';
import 'package:wafa_architect_ai/features/shell/presentation/settings_screen.dart';
import 'package:wafa_architect_ai/features/shell/presentation/wafa_shell_screen.dart';
import 'package:wafa_architect_ai/features/workspace/application/workspace_controller.dart';
import 'package:wafa_architect_ai/features/workspace/application/worktree_controller.dart';
import 'fakes/mock_workspace_repository.dart';
import 'fakes/mock_worktree_repository.dart';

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

final _settingsOverrides = [
      agentRepositoryProvider.overrideWithValue(const MockAgentRepository()),
      workspaceRepositoryProvider.overrideWithValue(
        const MockWorkspaceRepository(),
      ),
      sessionRepositoryProvider.overrideWithValue(
        const MockSessionRepository(),
      ),
      modelRouterRepositoryProvider.overrideWithValue(
        MockModelRouterRepository(),
      ),
      mcpRepositoryProvider.overrideWithValue(MockMcpRepository()),
      budgetRepositoryProvider.overrideWithValue(MockMcpRepository()),
      orchestratorRepositoryProvider.overrideWithValue(
        MockOrchestratorRepository(),
      ),
      approvalRepositoryProvider.overrideWithValue(
        MockOrchestratorRepository(),
      ),
      settingsToolsRepositoryProvider.overrideWithValue(
        MockSettingsToolsRepository(),
      ),
    ];

void main() {
  group('RemoteSettingsToolsRepository', () {
    late Dio dio;
    late _FakeAdapter adapter;

    setUp(() {
      dio = Dio(BaseOptions(baseUrl: 'http://localhost:3333'));
      adapter = _FakeAdapter((options) async {
        switch ((options.method, options.path)) {
          case ('GET', '/api/project/rules'):
            return _json(
              '{"exists":true,"filePath":"WAFA.md","content":"# rules"}',
            );
          case ('PUT', '/api/project/rules'):
            return _json('{"ok":true}');
          case ('POST', '/api/project/rules/generate'):
            return _json(
              '{"ok":true,"filePath":"WAFA.md","content":"# generated"}',
            );
          case ('POST', '/api/rag/sync'):
            return _json('{"ok":true,"indexedFiles":7,"skippedFiles":1}');
          case ('GET', '/api/brain/insights'):
            return _json(
              '{"insights":[{"id":"i1","topic":"Riverpod","stack":"flutter","summary":"Use Notifier","sourceUrls":["https://example.dev"]}]}',
            );
          case ('POST', '/api/brain/learn'):
            return _json('{"ok":true}');
          case ('GET', '/api/flutter/status'):
            return _json(
              '{"dartMcpAvailable":true,"fvmDetected":true,"sdkPath":"/opt/flutter","activeDtdUri":"ws://127.0.0.1:8181/a","availableMcpTools":["flutter_hot_reload"]}',
            );
          case ('POST', '/api/flutter/dtd/connect'):
            return _json('{"ok":true,"connected":true,"message":"connected"}');
          case ('POST', '/api/flutter/hot-reload'):
            return _json('{"ok":true,"reloaded":true}');
          case ('POST', '/api/flutter/audit'):
            return _json('{"ok":true,"patchedFiles":["lib/a.dart"]}');
          case ('POST', '/api/blueprints/permissions'):
            return _json('{"ok":true,"permissionsConfigured":["camera"]}');
          case ('POST', '/api/flutter/golden-qa'):
            return _json('{"ok":true,"message":"goldens ok"}');
          case ('POST', '/api/flutter/release/prepare'):
            return _json(
              '{"ok":true,"filesCreated":["release-notes.md"]}',
            );
          case ('GET', '/api/analytics/usage'):
            return _json(
              '{"totals":{"inputTokens":10,"outputTokens":5,"totalTokens":15,"estimatedCostUsd":0.01,"callCount":2},'
              '"byModel":[{"modelId":"m1","modelName":"Model 1","totalTokens":15,"estimatedCostUsd":0.01,"calls":2}],'
              '"byProject":[{"projectPath":"/Users/me/proj","totalTokens":15,"estimatedCostUsd":0.01}],'
              '"recentLogs":[{"id":"l1","role":"backend","modelId":"m1","inputTokens":10,"outputTokens":5}]}',
            );
          case ('DELETE', '/api/analytics/usage'):
            return _json('{"ok":true}');
          default:
            return _json('{"error":"not found"}', 404);
        }
      });
      dio.httpClientAdapter = adapter;
    });

    test('rules, RAG, and brain endpoints are wired', () async {
      final repo = RemoteSettingsToolsRepository(dio: dio);

      final rules = (await repo.fetchProjectRules('/Users/me/proj'))
          .fold((_) => null, (r) => r)!;
      expect(rules.exists, isTrue);
      expect(rules.content, '# rules');
      expect(adapter.lastRequest!.queryParameters['root'], '/Users/me/proj');

      expect(
        (await repo.saveProjectRules(
          projectPath: '/Users/me/proj',
          content: '# new',
        ))
            .isRight,
        isTrue,
      );
      expect(adapter.lastRequest!.method, 'PUT');

      final generated = (await repo.generateProjectRules(
        projectPath: '/Users/me/proj',
      ))
          .fold((_) => null, (g) => g)!;
      expect(generated.content, '# generated');

      final sync = (await repo.syncRag(
        projectPath: '/Users/me/proj',
        stack: 'flutter',
        fullReindex: true,
      ))
          .fold((_) => null, (s) => s)!;
      expect(sync.indexedFiles, 7);
      expect(
        (adapter.lastRequest!.data as Map<String, dynamic>)['fullReindex'],
        isTrue,
      );

      expect(
        (await repo.learn(topic: 'Riverpod', stack: 'flutter')).isRight,
        isTrue,
      );
      final insights =
          (await repo.fetchInsights()).fold((_) => null, (i) => i)!;
      expect(insights.single.summary, 'Use Notifier');
    });

    test('Flutter DevTools and release endpoints are wired', () async {
      final repo = RemoteSettingsToolsRepository(dio: dio);

      final status =
          (await repo.fetchFlutterStatus(root: '/Users/me/proj'))
              .fold((_) => null, (s) => s)!;
      expect(status.dartMcpAvailable, isTrue);
      expect(status.hasActiveDtd, isTrue);

      expect(
        (await repo.connectFlutterDtd(
          projectPath: '/Users/me/proj',
          dtdUri: 'ws://127.0.0.1:8181/a',
        ))
            .isRight,
        isTrue,
      );
      expect(
        (await repo.hotReloadFlutter(projectPath: '/Users/me/proj')).isRight,
        isTrue,
      );
      final audit = (await repo.auditFlutter(
        projectPath: '/Users/me/proj',
        mode: 'size',
      ))
          .fold((_) => null, (a) => a)!;
      expect(audit.details, contains('lib/a.dart'));

      final permissions = (await repo.configurePermissions(
        projectPath: '/Users/me/proj',
        permissions: const ['camera'],
      ))
          .fold((_) => null, (a) => a)!;
      expect(permissions.details, contains('camera'));
      expect(
        (adapter.lastRequest!.data as Map<String, dynamic>)['permissions'],
        ['camera'],
      );

      expect(
        (await repo.runGoldenQa(projectPath: '/Users/me/proj')).isRight,
        isTrue,
      );
      final release = (await repo.prepareRelease(
        projectPath: '/Users/me/proj',
        bumpType: 'minor',
        appName: 'Wafa',
      ))
          .fold((_) => null, (a) => a)!;
      expect(release.details, contains('release-notes.md'));
    });

    test('telemetry usage parses and resets', () async {
      final repo = RemoteSettingsToolsRepository(dio: dio);
      final usage = (await repo.fetchUsage(projectPath: '/Users/me/proj'))
          .fold((_) => null, (u) => u)!;
      expect(usage.totals.totalTokens, 15);
      expect(usage.byModel.single.modelName, 'Model 1');
      expect(usage.recentLogs.single.role, 'backend');

      expect((await repo.resetUsage()).isRight, isTrue);
      expect(adapter.lastRequest!.method, 'DELETE');
    });
  });

  group('RemoteModelRouterRepository settings actions', () {
    late Dio dio;
    late _FakeAdapter adapter;

    setUp(() {
      dio = Dio(BaseOptions(baseUrl: 'http://localhost:3333'));
      adapter = _FakeAdapter((options) async {
        switch ((options.method, options.path)) {
          case ('POST', '/api/models/register'):
            return _json(
              '{"model":{"id":"custom-1","label":"Custom","modelName":"gpt-x","provider":"openai","tier":"coding"}}',
            );
          case ('POST', '/api/models/custom-1/test'):
            return _json('{"ok":true,"modelId":"custom-1","latencyMs":12}');
          case ('DELETE', '/api/models/custom-1'):
            return _json('{"ok":true}');
          case ('GET', '/api/models/ollama/local'):
            return _json('{"models":["qwen2.5-coder:7b","llama3.2:latest"]}');
          case ('DELETE', '/api/agents/roles/all'):
            return _json('{"ok":true}');
          default:
            return _json('{"error":"not found"}', 404);
        }
      });
      dio.httpClientAdapter = adapter;
    });

    test('register, test, delete, discover, and role reset are wired',
        () async {
      final repo = RemoteModelRouterRepository(dio: dio);

      final model = (await repo.registerModel(
        const ModelRegistrationDraft(
          id: 'custom-1',
          label: 'Custom',
          provider: 'openai',
          modelName: 'gpt-x',
        ),
      ))
          .fold((_) => null, (m) => m)!;
      expect(model.id, 'custom-1');
      expect(adapter.lastRequest!.path, '/api/models/register');

      final test = (await repo.testModel('custom-1'))
          .fold((_) => null, (t) => t)!;
      expect(test.ok, isTrue);
      expect(test.latencyMs, 12);
      expect(adapter.lastRequest!.path, '/api/models/custom-1/test');

      expect((await repo.deleteModel('custom-1')).isRight, isTrue);
      expect(adapter.lastRequest!.method, 'DELETE');

      final discovered =
          (await repo.discoverLocalOllamaModels()).fold((_) => null, (m) => m)!;
      expect(discovered.map((m) => m.modelName), contains('qwen2.5-coder:7b'));
      expect(discovered.first.isLocalOllama, isTrue);

      expect((await repo.resetAgentRoles()).isRight, isTrue);
      expect(adapter.lastRequest!.path, '/api/agents/roles/all');
    });
  });

  testWidgets('SettingsScreen exposes all eight categories at 260dp',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: _settingsOverrides,
        child: MaterialApp(
          theme: buildWafaTheme(),
          home: Scaffold(
            body: SettingsScreen(onClose: () {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final sidebar = tester.getSize(find.byKey(const Key('settings-sidebar')));
    expect(sidebar.width, 260);
    for (final category in SettingsCategory.values) {
      expect(find.text(category.label), findsWidgets, reason: category.label);
    }
    expect(find.text('Appearance'), findsOneWidget);

    Future<void> openCategory(String label) async {
      await tester.tap(find.text(label).first);
      await tester.pumpAndSettle();
    }

    await openCategory('AI Providers');
    expect(find.text('Choose where your models come from.'), findsOneWidget);
    expect(find.text('Add AI Provider'), findsOneWidget);
    expect(find.text('ACTIVE MODEL'), findsNothing);

    await openCategory('Agent Roles');
    expect(find.text('Agent roles'), findsOneWidget);
    expect(find.text('Reset All Roles'), findsOneWidget);

    await openCategory('MCP Servers');
    expect(find.text('MCP servers'), findsOneWidget);

    await openCategory('Budget Guard');
    expect(find.text('Budget guard'), findsOneWidget);

    await openCategory('Project Rules');
    expect(find.text('Project rules'), findsOneWidget);
    expect(find.text('Sync RAG'), findsOneWidget);

    await openCategory('Flutter Tools');
    expect(find.text('Flutter tools'), findsOneWidget);
    expect(find.text('Connect DTD'), findsOneWidget);
    expect(find.text('Prepare Release'), findsOneWidget);

    await openCategory('Usage & Cost');
    expect(find.text('Usage & cost'), findsOneWidget);
  });

  testWidgets('Specialist role model picker supports search and selection',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: _settingsOverrides,
        child: MaterialApp(
          theme: buildWafaTheme(),
          home: Scaffold(
            body: SettingsScreen(onClose: () {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Agent Roles').first);
    await tester.pumpAndSettle();

    // Fixture pins every role to Local Ollama; scroll the first role into
    // view, then open its picker via the stable per-role key.
    final picker = find.byKey(const Key('role-model-picker-orchestrator'));
    await tester.ensureVisible(find.text('Orchestrator').first);
    await tester.pumpAndSettle();
    await tester.tap(picker);
    await tester.pumpAndSettle();

    expect(find.text('Select model for Orchestrator'), findsOneWidget);
    expect(find.byType(TextField), findsWidgets);

    // Models are grouped under provider headers with filter chips above
    // the list (fixture: Local Ollama, Google, OpenRouter — 1 model each).
    expect(find.text('LOCAL OLLAMA'), findsOneWidget);
    expect(find.text('GOOGLE GEMINI'), findsOneWidget);
    expect(find.text('OPENROUTER'), findsOneWidget);
    expect(find.text('All providers'), findsOneWidget);
    expect(find.text('Local Ollama (1)'), findsOneWidget);
    expect(find.text('Google Gemini (1)'), findsOneWidget);
    expect(find.text('OpenRouter (1)'), findsOneWidget);

    // Chip filters to one provider and hides the others (and Auto).
    await tester.tap(find.text('OpenRouter (1)'));
    await tester.pumpAndSettle();
    expect(find.text('OPENROUTER'), findsOneWidget);
    expect(find.text('OpenRouter Claude Sonnet 4'), findsOneWidget);
    expect(find.text('GEMINI'), findsNothing);
    expect(find.text('Gemini 3.8 Flash (Fast)'), findsNothing);
    expect(find.text('Auto (smart routing)'), findsNothing);
    await tester.tap(find.text('OpenRouter (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Auto (smart routing)'), findsOneWidget);

    // Group header collapses its models (title-bar selector pattern).
    await tester.tap(find.text('OPENROUTER'));
    await tester.pumpAndSettle();
    expect(find.text('OpenRouter Claude Sonnet 4'), findsNothing);
    await tester.tap(find.text('OPENROUTER'));
    await tester.pumpAndSettle();
    expect(find.text('OpenRouter Claude Sonnet 4'), findsOneWidget);

    // Search narrows the list via the shared model matcher. Target the
    // dialog's field specifically — the settings sidebar now has its own
    // search field, so `.first` would match the wrong TextField.
    await tester.enterText(
      find.descendant(
        of: find.byType(WafaModalShell),
        matching: find.byType(TextField),
      ),
      'gemini',
    );
    await tester.pumpAndSettle();
    expect(find.text('Gemini 3.8 Flash (Fast)'), findsOneWidget);
    expect(find.text('OpenRouter Claude Sonnet 4'), findsNothing);

    // Selecting a result pins it and closes the picker.
    await tester.tap(find.text('Gemini 3.8 Flash (Fast)'));
    await tester.pumpAndSettle();
    expect(find.text('Select model for Orchestrator'), findsNothing);
    expect(
      find.descendant(
        of: picker,
        matching: find.text('Gemini 3.8 Flash (Fast)'),
      ),
      findsOneWidget,
    );

    // Reopen, clear, and choose Auto (smart routing) instead.
    await tester.ensureVisible(find.text('Orchestrator').first);
    await tester.pumpAndSettle();
    await tester.tap(picker);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Auto (smart routing)'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: picker,
        matching: find.text('Auto (smart routing)'),
      ),
      findsOneWidget,
    );

    // A no-match query shows the empty state instead of a blank list.
    await tester.tap(picker);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(WafaModalShell),
        matching: find.byType(TextField),
      ),
      'zzzznope',
    );
    await tester.pumpAndSettle();
    expect(find.text('No models match "zzzznope".'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Select model for Orchestrator'), findsNothing);
  });

  testWidgets('Cmd+, and the sidebar gear open the Settings workspace',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ..._settingsOverrides,
          worktreeRepositoryProvider.overrideWithValue(
            MockWorktreeRepository(),
          ),
          agileRepositoryProvider.overrideWithValue(MockAgileRepository()),
        ],
        child: MaterialApp(
          theme: buildWafaTheme(),
          home: const WafaShellScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Cmd+, opens settings.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.comma);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings-screen')), findsOneWidget);

    // Esc closes it.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings-screen')), findsNothing);

    // The sidebar gear reopens it.
    await tester.tap(find.bySemanticsLabel('Open Settings'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings-screen')), findsOneWidget);
  });
}
