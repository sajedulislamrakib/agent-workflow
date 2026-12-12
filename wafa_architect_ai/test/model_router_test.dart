import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafa_architect_ai/core/theme/wafa_theme.dart';
import 'package:wafa_architect_ai/features/chat/domain/chat_models.dart';
import 'package:wafa_architect_ai/features/chat/presentation/agent_lane_strip.dart';
import 'package:wafa_architect_ai/features/engine/application/model_router_controller.dart';
import 'fakes/mock_model_router_repository.dart';
import 'package:wafa_architect_ai/features/engine/data/remote_model_router_repository.dart';
import 'package:wafa_architect_ai/features/engine/domain/agent_role.dart';
import 'package:wafa_architect_ai/features/shell/application/layout_controller.dart';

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

void main() {
  test('agent role helpers map ids, phases, and reasoning effort', () {
    expect(agentRoleFromId('backend'), AgentRole.backend);
    expect(AgentRole.backend.phase, AgentPhase.implementation);
    expect(AgentRole.docs.phase, AgentPhase.delivery);
    expect(agentRoleLabel('qa'), 'QA');
    expect(reasoningEffortFromString('HIGH'), ReasoningEffort.high);
    expect(reasoningEffortFromString(null), ReasoningEffort.auto);
  });

  group('RemoteModelRouterRepository', () {
    late Dio dio;
    late _FakeAdapter adapter;

    setUp(() {
      dio = Dio(BaseOptions(baseUrl: 'http://localhost:3333'));
      adapter = _FakeAdapter((options) async {
        switch (options.path) {
          case '/api/models':
            return _json(
              '{"models":[{"id":"local-ollama","label":"Local Ollama","modelName":"qwen2.5-coder:7b","provider":"ollama","tier":"coding"},{"id":"gemini-coding","label":"Gemini Coding","modelName":"gemini-3.8-flash","tier":"coding"}],"activeOverride":{"id":"gemini-coding"}}',
            );
          case '/api/agents/roles':
            return _json(
              '{"roles":[{"role":"backend","title":"Senior Backend Engineer","pinnedModel":"gemini-coding","reasoningEffort":"high"},{"role":"qa","title":"QA Engineer"}]}',
            );
          default:
            return _json('{"ok":true}');
        }
      });
      dio.httpClientAdapter = adapter;
    });

    test('fetchCatalog parses models and active override', () async {
      final repo = RemoteModelRouterRepository(dio: dio);
      final result = await repo.fetchCatalog();
      final catalog = result.fold((_) => null, (c) => c)!;
      expect(catalog.models, hasLength(2));
      expect(catalog.models.first.isLocalOllama, isTrue);
      expect(catalog.activeOverrideId, 'gemini-coding');
    });

    test('fetchCatalog surfaces offline failure (no fake fallback catalog)',
        () async {
      dio.httpClientAdapter = _FakeAdapter((options) async {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        );
      });
      final repo = RemoteModelRouterRepository(dio: dio);
      final result = await repo.fetchCatalog();
      expect(result.isLeft, isTrue);
    });

    test('fetchAgentRoles parses assignments', () async {
      final repo = RemoteModelRouterRepository(dio: dio);
      final roles =
          (await repo.fetchAgentRoles()).fold((_) => null, (r) => r)!;
      final backend = roles.firstWhere((r) => r.role == AgentRole.backend);
      expect(backend.pinnedModelId, 'gemini-coding');
      expect(backend.reasoningEffort, ReasoningEffort.high);
    });

    test('selectModel posts modelId and updateAgentRole PUTs the role path',
        () async {
      final repo = RemoteModelRouterRepository(dio: dio);
      expect((await repo.selectModel('gemini-coding')).isRight, isTrue);
      expect(adapter.lastRequest!.path, '/api/models/select');
      expect(
        (adapter.lastRequest!.data as Map<String, dynamic>)['modelId'],
        'gemini-coding',
      );

      expect(
        (await repo.updateAgentRole(
          role: AgentRole.architect,
          modelId: 'local-ollama',
          reasoningEffort: ReasoningEffort.medium,
        ))
            .isRight,
        isTrue,
      );
      expect(adapter.lastRequest!.path, '/api/agents/roles/architect');
      final body = adapter.lastRequest!.data as Map<String, dynamic>;
      expect(body['modelId'], 'local-ollama');
      expect(body['reasoningEffort'], 'medium');
    });
  });

  test('ModelRouterController loads defaults and applies selections', () async {
    final container = ProviderContainer(
      overrides: [
        modelRouterRepositoryProvider.overrideWithValue(
          MockModelRouterRepository(),
        ),
      ],
    );
    addTearDown(container.dispose);

    final initial = container.read(modelRouterControllerProvider);
    // Empty until GET /api/models responds — no hardcoded catalog defaults.
    expect(initial.models, isEmpty);

    await Future<void>.delayed(Duration.zero);

    final loaded = container.read(modelRouterControllerProvider);
    expect(loaded.isLoaded, isTrue);
    expect(loaded.models, isNotEmpty);
    expect(loaded.activeOverrideId, kLocalOllamaModelId);
    expect(loaded.roles, hasLength(AgentRole.values.length));

    await container
        .read(modelRouterControllerProvider.notifier)
        .selectModel('gemini-coding');
    expect(
      container.read(modelRouterControllerProvider).activeOverrideId,
      'gemini-coding',
    );
    expect(container.read(modelContextProvider).modelId, 'gemini-coding');

    await container.read(modelRouterControllerProvider.notifier).updateRole(
          AgentRole.backend,
          modelId: 'gemini-coding',
          reasoningEffort: ReasoningEffort.high,
        );
    final assigned = container
        .read(modelRouterControllerProvider)
        .assignmentFor(AgentRole.backend)!;
    expect(assigned.pinnedModelId, 'gemini-coding');
    expect(assigned.reasoningEffort, ReasoningEffort.high);
  });

  testWidgets('AgentLaneStrip renders active and completed specialist lanes',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildWafaTheme(),
        home: const Scaffold(
          body: SizedBox(
            width: 900,
            child: AgentLaneStrip(
              lanes: [
                AgentLaneInfo(
                  role: 'backend',
                  status: 'writing lib/main.dart',
                  active: true,
                ),
                AgentLaneInfo(role: 'qa', status: 'verified', active: false),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Backend'), findsOneWidget);
    expect(find.text('QA'), findsOneWidget);
    expect(find.text('SPECIALIST LANES'), findsOneWidget);
  });
}