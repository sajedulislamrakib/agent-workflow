import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafa_architect_ai/core/theme/wafa_theme.dart';
import 'package:wafa_architect_ai/features/engine/application/model_router_controller.dart';
import 'package:wafa_architect_ai/features/engine/data/remote_model_router_repository.dart';
import 'package:wafa_architect_ai/features/engine/domain/agent_role.dart';
import 'package:wafa_architect_ai/features/shell/presentation/add_provider_dialog.dart';

import 'fakes/mock_model_router_repository.dart';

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
  group('RemoteModelRouterRepository.discoverProviderModels', () {
    test('posts discovery draft and parses offered models', () async {
      final adapter = _FakeAdapter((options) async {
        return _json(
          '{"models":[{"id":"acme-fast","label":"Acme Fast","contextLength":32000},'
          '{"id":"acme-smart","label":"acme-smart"}]}',
        );
      });
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:3333'))
        ..httpClientAdapter = adapter;
      final repo = RemoteModelRouterRepository(dio: dio);

      final result = await repo.discoverProviderModels(
        const ProviderDiscoveryDraft(
          providerType: 'openai-compatible',
          baseUrl: 'https://acme.example/v1',
          apiKey: 'test-key',
        ),
      );

      final models = result.fold((_) => null, (m) => m)!;
      expect(models.map((m) => m.id), ['acme-fast', 'acme-smart']);
      expect(models.first.contextLength, 32000);
      expect(adapter.lastRequest?.path, '/api/models/discover');
      final data = adapter.lastRequest?.data as Map<String, dynamic>;
      expect(data['providerType'], 'openai-compatible');
      expect(data['baseURL'], 'https://acme.example/v1');
      expect(data['apiKey'], 'test-key');
    });

    test('surfaces provider failure as Left (502), never fake models', () async {
      final adapter = _FakeAdapter(
        (options) async => _json('{"error":"provider unreachable"}', 502),
      );
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:3333'))
        ..httpClientAdapter = adapter;
      final repo = RemoteModelRouterRepository(dio: dio);

      final result = await repo.discoverProviderModels(
        const ProviderDiscoveryDraft(providerType: 'ollama'),
      );

      result.fold(
        (failure) => expect(failure.message, contains('provider unreachable')),
        (_) => fail('expected Left on provider failure'),
      );
    });

    test('register payload carries per-model reasoning effort', () async {
      final adapter = _FakeAdapter(
        (options) async => _json('{"model":{"id":"acme-smart","label":"Acme Smart","modelName":"acme-smart","provider":"openai-compatible","tier":"architect","reasoningEffort":"high"}}'),
      );
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:3333'))
        ..httpClientAdapter = adapter;
      final repo = RemoteModelRouterRepository(dio: dio);

      final result = await repo.registerModel(
        const ModelRegistrationDraft(
          id: 'acme-smart',
          label: 'Acme Smart',
          provider: 'openai-compatible',
          modelName: 'acme-smart',
          tier: 'architect',
          reasoningEffort: 'high',
        ),
      );

      expect(result.isRight, isTrue);
      final data = adapter.lastRequest?.data as Map<String, dynamic>;
      expect(data['reasoningEffort'], 'high');
      expect(data['tier'], 'architect');
    });
  });

  group('ModelRouterController provider discovery', () {
    test('discover stores models; batch register adds them to catalog', () async {
      final fake = MockModelRouterRepository();
      final container = ProviderContainer(
        overrides: [
          modelRouterRepositoryProvider.overrideWithValue(fake),
        ],
      );
      addTearDown(() {
        try {
          container.dispose();
        } catch (_) {}
      });
      final notifier = container.read(modelRouterControllerProvider.notifier);
      await Future<void>.delayed(Duration.zero); // initial load microtask

      final ok = await notifier.discoverProviderModels(
        const ProviderDiscoveryDraft(
          providerType: 'openai-compatible',
          baseUrl: 'https://acme.example/v1',
        ),
      );
      expect(ok, isTrue);
      expect(fake.lastDiscoveryDraft?.providerType, 'openai-compatible');
      final discovered =
          container.read(modelRouterControllerProvider).discoveredProviderModels;
      expect(discovered.map((m) => m.id), ['stub-fast-1', 'stub-smart-1']);

      final count = await notifier.registerModelsBatch([
        for (final m in discovered)
          ModelRegistrationDraft(
            id: 'acme-${m.id}',
            label: m.label,
            provider: 'openai-compatible',
            modelName: m.id,
            tier: 'coding',
          ),
      ]);
      expect(count, 2);
      final ids = container.read(modelRouterControllerProvider).models.map((m) => m.id);
      expect(ids, containsAll(['acme-stub-fast-1', 'acme-stub-smart-1']));
    });
  });

  testWidgets('AddProviderDialog discovers and registers selected models',
      (tester) async {
    final fake = MockModelRouterRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [modelRouterRepositoryProvider.overrideWithValue(fake)],
        child: MaterialApp(
          theme: buildWafaTheme(),
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => const AddProviderDialog(),
                  ),
                  child: const Text('open dialog'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open dialog'));
    await tester.pumpAndSettle();
    expect(find.text('Add custom provider'), findsOneWidget);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'acme');
    await tester.enterText(fields.at(2), 'https://acme.example/v1');

    await tester.tap(find.text('Discover models'));
    await tester.pumpAndSettle();
    expect(find.text('stub-fast-1'), findsOneWidget);
    expect(find.text('stub-smart-1'), findsOneWidget);
    expect(fake.lastDiscoveryDraft?.baseUrl, 'https://acme.example/v1');

    await tester.tap(find.text('Register 2 model(s)'));
    await tester.pumpAndSettle();

    expect(
      fake.models.map((m) => m.id),
      containsAll(['acme-stub-fast-1', 'acme-stub-smart-1']),
    );
    // Dialog popped after successful registration.
    expect(find.text('Add custom provider'), findsNothing);
  });
}
