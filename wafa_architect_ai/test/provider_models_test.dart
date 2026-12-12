import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wafa_architect_ai/core/error/either.dart';
import 'package:wafa_architect_ai/core/error/failures.dart';
import 'package:wafa_architect_ai/core/theme/wafa_theme.dart';
import 'package:wafa_architect_ai/features/chat/domain/chat_models.dart';
import 'package:wafa_architect_ai/features/engine/application/model_router_controller.dart';
import 'package:wafa_architect_ai/features/engine/domain/agent_role.dart';
import 'package:wafa_architect_ai/features/engine/domain/provider_grouping.dart';
import 'package:wafa_architect_ai/features/sessions/application/sessions_controller.dart';
import 'package:wafa_architect_ai/features/sessions/domain/session_models.dart';
import 'package:wafa_architect_ai/features/sessions/domain/session_repository.dart';
import 'package:wafa_architect_ai/features/shell/application/layout_controller.dart';
import 'package:wafa_architect_ai/features/shell/domain/shell_models.dart';
import 'package:wafa_architect_ai/features/shell/presentation/settings_models_section.dart';
import 'package:wafa_architect_ai/features/shell/presentation/title_bar_context_popover.dart';
import 'package:wafa_architect_ai/features/workspace/application/workspace_controller.dart';
import 'package:wafa_architect_ai/features/workspace/domain/project_repository.dart';
import 'package:wafa_architect_ai/features/workspace/domain/workspace_models.dart';

import 'fakes/mock_model_router_repository.dart';
import 'fakes/mock_workspace_repository.dart';

class _FakeSessionRepository implements SessionRepository {
  _FakeSessionRepository(this._sessions);

  final List<SessionItem> _sessions;
  Completer<Either<Failure, SessionItem>>? nextFetch;

  @override
  List<SessionItem> loadInitialSessions() => _sessions;

  @override
  Future<void> saveSessions(List<SessionItem> sessions) async {}

  @override
  Future<Either<Failure, List<SessionItem>>> fetchSessions() async =>
      Right(_sessions);

  @override
  Future<Either<Failure, SessionItem>> fetchSession(String sessionId) {
    final pending = nextFetch;
    if (pending != null) return pending.future;
    for (final s in _sessions) {
      if (s.id == sessionId) return Future.value(Right(s));
    }
    return Future.value(
      Left(ServerFailure(message: 'Unknown $sessionId', statusCode: 404)),
    );
  }

  @override
  Future<Either<Failure, Unit>> deleteSession(String sessionId) async =>
      const Right(unit);
}

class _FakeProjectRepository implements ProjectRepository {
  String? lastTreeRoot;

  @override
  Future<Either<Failure, ProjectTree>> loadProjectTree(String rootPath) async {
    lastTreeRoot = rootPath;
    return Right(
      ProjectTree(activeProjectPath: rootPath, files: ['lib/main.dart']),
    );
  }

  @override
  Future<Either<Failure, ProjectTree>> openProject({
    required String sessionId,
    required String projectPath,
    bool createIfMissing = false,
  }) async =>
      Right(ProjectTree(activeProjectPath: projectPath, files: const []));

  @override
  Future<Either<Failure, String>> readProjectFile(
    String rootPath,
    String relativePath,
  ) async => const Right('');

  @override
  Future<Either<Failure, ProjectBackendInfo>> loadBackendInfo(
    String rootPath,
  ) async => Right(
    ProjectBackendInfo(activeProjectPath: rootPath, detectedBackends: const []),
  );
}

SessionItem _session(String id, String path, List<ChatMessage> messages) {
  return SessionItem(
    id: id,
    title: 'Thread $id',
    updatedAt: DateTime(2026, 12, 8),
    displayTime: 'Today',
    stack: 'Flutter',
    workspaceId: path,
    activeProjectPath: path,
    messages: messages,
  );
}

const _userMsg = ChatMessage(
  id: 'u1',
  role: ChatRole.user,
  content: 'hello',
  timestamp: '12:00 PM',
);

void main() {
  group('provider grouping (domain)', () {
    test('groups by provider with names, counts, and base URL preview', () {
      const models = [
        RouterModel(
          id: 'local-ollama',
          label: 'Local Ollama (qwen2.5-coder:7b)',
          modelName: 'qwen2.5-coder:7b',
          tier: 'coding',
          provider: 'ollama',
          isLocalOllama: true,
        ),
        RouterModel(
          id: 'gemini-fast',
          label: 'Gemini Fast',
          modelName: 'gemini-3.8-flash',
          tier: 'fast',
          provider: 'google',
        ),
        RouterModel(
          id: 'gemini-coding',
          label: 'Gemini Coding',
          modelName: 'gemini-3.8-flash',
          tier: 'coding',
          provider: 'google',
          isFavorite: true,
        ),
        RouterModel(
          id: 'openrouter-coder',
          label: 'OpenRouter Claude',
          modelName: 'anthropic/claude-sonnet-4',
          tier: 'coding',
          provider: 'openai-compatible',
          providerId: 'openrouter',
          providerName: 'OpenRouter',
          baseURL: 'https://openrouter.ai/api/v1',
        ),
      ];
      final groups = groupModelsByProvider(models);
      expect(groups.map((g) => g.id), ['ollama', 'google', 'openrouter']);
      expect(groups.map((g) => g.name), [
        'Local Ollama',
        'Google Gemini',
        'OpenRouter',
      ]);
      expect(groups[1].modelCount, 2);
      expect(groups[1].favoriteCount, 1);
      expect(groups[2].baseURL, 'https://openrouter.ai/api/v1');
      expect(groups[0].baseURL, 'http://localhost:11434/v1');
      expect(groups[0].type, 'ollama');
      expect(groups[1].type, 'google');
      expect(groups[2].type, 'openai-compatible');
    });

    test('fuzzy search matches label, id, model name, and provider', () {
      const model = RouterModel(
        id: 'openrouter-coder',
        label: 'OpenRouter Claude Sonnet',
        modelName: 'anthropic/claude-sonnet-4',
        tier: 'coding',
        provider: 'openrouter',
      );
      expect(modelMatchesSearch(model, 'claude'), isTrue);
      expect(modelMatchesSearch(model, 'openrouter coder'), isTrue);
      expect(modelMatchesSearch(model, 'opnrouter cld'), isTrue);
      expect(modelMatchesSearch(model, 'gemini'), isFalse);
      expect(modelMatchesSearch(model, ''), isTrue);
    });

    test('RouterModel.fromJson parses provider fields and favorite flags', () {
      final model = RouterModel.fromJson(const {
        'id': 'th-1',
        'label': 'TokenHarbor Coder',
        'modelName': 'coder-v2',
        'tier': 'coding',
        'providerId': 'tokenharbor',
        'providerName': 'TokenHarbor',
        'providerType': 'openai-compatible',
        'baseURL': 'https://tokenharbor.example/v1',
        'isFavorite': true,
      });
      expect(model.providerId, 'tokenharbor');
      expect(model.providerName, 'TokenHarbor');
      expect(model.providerType, 'openai-compatible');
      expect(model.baseURL, 'https://tokenharbor.example/v1');
      expect(model.isFavorite, isTrue);
      expect(providerNameFor(model), 'TokenHarbor');
    });
  });

  group('ModelRouterController favorites + auto routing', () {
    test('persisted favorites load and toggling survives via prefs', () async {
      SharedPreferences.setMockInitialValues(const {
        kFavoriteModelsPrefsKey: ['gemini-fast'],
      });
      final prefs = await SharedPreferences.getInstance();
      final repo = MockModelRouterRepository();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          modelRouterRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      // First read builds the controller and schedules its catalog load.
      container.read(modelRouterControllerProvider);
      for (var i = 0; i < 5; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      final loaded = container.read(modelRouterControllerProvider);
      expect(loaded.favoriteModelIds, contains('gemini-fast'));
      expect(
        loaded.models.firstWhere((m) => m.id == 'gemini-fast').isFavorite,
        isTrue,
      );

      final notifier = container.read(modelRouterControllerProvider.notifier);
      notifier.toggleFavorite('gemini-fast');
      notifier.toggleFavorite('openrouter-coder');
      final after = container.read(modelRouterControllerProvider);
      expect(after.favoriteModelIds, {'openrouter-coder'});
      expect(
        after.models.firstWhere((m) => m.id == 'openrouter-coder').isFavorite,
        isTrue,
      );
      await Future<void>.delayed(Duration.zero);
      expect(
        prefs.getStringList(kFavoriteModelsPrefsKey),
        containsAll(['openrouter-coder']),
      );
    });

    test('selectModel(null) pins Auto Smart Routing', () async {
      final repo = MockModelRouterRepository();
      final container = ProviderContainer(
        overrides: [modelRouterRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);
      await Future<void>.delayed(Duration.zero);

      final notifier = container.read(modelRouterControllerProvider.notifier);
      await notifier.selectModel(null);
      final state = container.read(modelRouterControllerProvider);
      expect(state.activeOverrideId, '');
      expect(state.isAutoRouting, isTrue);
      final catalog = (await repo.fetchCatalog()).fold((_) => null, (c) => c)!;
      expect(catalog.activeOverrideId, isNull);
    });
  });

  group('session hydration + workspace sync (Fix 1)', () {
    test(
      'selectSession sets loading, hydrates messages, clears loading',
      () async {
        final hydrated = _session('s2', '/Users/me/proj', const [
          _userMsg,
          ChatMessage(
            id: 'a1',
            role: ChatRole.assistant,
            content: 'answer',
            timestamp: '12:01 PM',
          ),
        ]);
        final repo = _FakeSessionRepository([
          _session('s1', '', const []),
          _session('s2', '/Users/me/proj', const []),
        ]);
        final container = ProviderContainer(
          overrides: [sessionRepositoryProvider.overrideWithValue(repo)],
        );
        addTearDown(container.dispose);
        await Future<void>.delayed(Duration.zero);

        final completer = Completer<Either<Failure, SessionItem>>();
        repo.nextFetch = completer;
        final notifier = container.read(sessionsControllerProvider.notifier);
        notifier.selectSession('s2');
        await Future<void>.delayed(Duration.zero);
        final loading = container.read(sessionsControllerProvider);
        expect(loading.activeSessionId, 's2');
        expect(loading.loadingSessionId, 's2');
        expect(loading.isLoadingSession, isTrue);

        completer.complete(Right(hydrated));
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
        final done = container.read(sessionsControllerProvider);
        expect(done.loadingSessionId, isNull);
        expect(done.activeSession?.id, 's2');
        expect(done.activeSession?.messages, hasLength(2));
        expect(done.activeSession?.activeProjectPath, '/Users/me/proj');
      },
    );

    test(
      'hydration syncs activeProjectPath and refreshes the file tree',
      () async {
        final repo = _FakeSessionRepository([
          _session('s1', '', const []),
          _session('s2', '/Users/me/proj', const [_userMsg]),
        ]);
        final projects = _FakeProjectRepository();
        final container = ProviderContainer(
          overrides: [
            sessionRepositoryProvider.overrideWithValue(repo),
            projectRepositoryProvider.overrideWithValue(projects),
            workspaceRepositoryProvider.overrideWithValue(
              const MockWorkspaceRepository(),
            ),
          ],
        );
        addTearDown(container.dispose);
        // Build workspace first so its sessions listener is registered.
        container.read(workspaceControllerProvider);
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);

        container.read(sessionsControllerProvider.notifier).selectSession('s2');
        for (var i = 0; i < 5; i++) {
          await Future<void>.delayed(Duration.zero);
        }
        final ws = container.read(workspaceControllerProvider);
        expect(projects.lastTreeRoot, '/Users/me/proj');
        expect(ws.activeProjectPath, '/Users/me/proj');
        expect(ws.activeWorkspace?.rootPath, '/Users/me/proj');
      },
    );
  });

  testWidgets(
    'model selector popover: search, favorites, groups, stars, auto',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const models = [
        RouterModel(
          id: 'local-ollama',
          label: 'Local Ollama',
          modelName: 'qwen2.5-coder:7b',
          tier: 'coding',
          provider: 'ollama',
          isLocalOllama: true,
        ),
        RouterModel(
          id: 'gemini-fast',
          label: 'Gemini Fast',
          modelName: 'gemini-3.8-flash',
          tier: 'fast',
          provider: 'google',
          isFavorite: true,
        ),
        RouterModel(
          id: 'openrouter-coder',
          label: 'OpenRouter Claude',
          modelName: 'anthropic/claude-sonnet-4',
          tier: 'coding',
          provider: 'openrouter',
        ),
      ];
      String? selected = 'unset';
      final starred = <String>[];

      await tester.pumpWidget(
        MaterialApp(
          theme: buildWafaTheme(),
          home: Scaffold(
            body: Align(
              alignment: Alignment.topRight,
              child: TitleBarContextPopover(
                modelContext: const ModelContextConfig(),
                onUpdate: (_) {},
                routerModels: models,
                activeModelId: 'local-ollama',
                favoriteModelIds: const {'gemini-fast'},
                onToggleFavorite: starred.add,
                onSelectModel: (id) => selected = id ?? 'null-auto',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Local • Flutter + Supabase'));
      await tester.pumpAndSettle();

      expect(find.text('Auto Smart Routing'), findsOneWidget);
      expect(find.text('★ FAVORITES / STARRED'), findsOneWidget);
      expect(find.text('LOCAL OLLAMA'), findsOneWidget);
      expect(find.text('GOOGLE GEMINI'), findsOneWidget);
      expect(find.text('OPENROUTER'), findsOneWidget);

      // Fuzzy search filters across provider + model name.
      await tester.enterText(find.byType(TextField).first, 'openrouter');
      await tester.pumpAndSettle();
      expect(find.text('OpenRouter Claude'), findsWidgets);
      expect(find.text('Gemini Fast'), findsNothing);

      // Star toggle fires without selecting.
      await tester.tap(find.bySemanticsLabel('Star OpenRouter Claude'));
      await tester.pumpAndSettle();
      expect(starred, contains('openrouter-coder'));

      // Auto row selects null (Auto Smart Routing).
      await tester.enterText(find.byType(TextField).first, '');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Auto Smart Routing'));
      await tester.pumpAndSettle();
      expect(selected, 'null-auto');
    },
  );

  testWidgets(
    'Settings models pane renders provider tiles and opens explorer',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            modelRouterRepositoryProvider.overrideWithValue(
              MockModelRouterRepository(),
            ),
          ],
          child: MaterialApp(
            theme: buildWafaTheme(),
            home: const Scaffold(
              body: SingleChildScrollView(
                padding: EdgeInsets.all(24),
                child: SettingsModelsSection(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Minimal Kilo-style provider rows; no active-model chip wall.
      expect(find.text('Local Ollama'), findsWidgets);
      expect(find.text('Google Gemini'), findsOneWidget);
      expect(find.text('OpenRouter'), findsOneWidget);
      expect(find.text('Add AI Provider'), findsWidgets);
      expect(find.text('Auto Smart Routing'), findsNothing);
      expect(find.text('Test Connection'), findsNothing);

      // Expanding the OpenRouter row reveals its actions.
      await tester.tap(find.bySemanticsLabel('Expand OpenRouter'));
      await tester.pumpAndSettle();
      expect(find.text('Test Connection'), findsWidgets);
      expect(find.text('Add More Models'), findsWidgets);

      // Browse Models opens the dedicated provider models explorer.
      await tester.tap(find.text('Browse Models').first);
      await tester.pumpAndSettle();
      expect(find.text('Provider Models'), findsOneWidget);
      expect(find.text('All Providers'), findsOneWidget);
      expect(find.text('OpenRouter Claude Sonnet 4'), findsWidgets);
    },
  );

  testWidgets(
    'removing a provider shows WafaModalShell confirmation and deletes models',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            modelRouterRepositoryProvider.overrideWithValue(
              MockModelRouterRepository(),
            ),
          ],
          child: MaterialApp(
            theme: buildWafaTheme(),
            home: const Scaffold(
              body: SingleChildScrollView(
                padding: EdgeInsets.all(24),
                child: SettingsModelsSection(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('OpenRouter'), findsOneWidget);

      // Regression: the old Material AlertDialog confirmation crashed with
      // "LayoutBuilder does not support returning intrinsic dimensions"
      // because WafaButton wrapped its label in a LayoutBuilder.
      await tester.tap(find.bySemanticsLabel('Remove OpenRouter provider'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Remove OpenRouter?'), findsOneWidget);
      expect(find.text('This deletes 1 registered model(s) for OpenRouter. Built-in presets are kept.'), findsOneWidget);

      await tester.tap(find.text('Remove Provider'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Remove OpenRouter?'), findsNothing);
      expect(find.text('OpenRouter'), findsNothing);
      expect(find.text('Local Ollama'), findsWidgets);
    },
  );
}
