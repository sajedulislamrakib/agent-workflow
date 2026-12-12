import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafa_architect_ai/core/error/either.dart';
import 'package:wafa_architect_ai/core/error/failures.dart';
import 'package:wafa_architect_ai/core/theme/wafa_theme.dart';
import 'package:wafa_architect_ai/features/engine/application/engine_controller.dart';
import 'fakes/mock_agent_repository.dart';
import 'package:wafa_architect_ai/features/workspace/application/workspace_controller.dart';
import 'package:wafa_architect_ai/features/workspace/application/worktree_controller.dart';
import 'fakes/mock_workspace_repository.dart';
import 'fakes/mock_worktree_repository.dart';
import 'package:wafa_architect_ai/features/workspace/data/remote_worktree_repository.dart';
import 'package:wafa_architect_ai/features/workspace/domain/project_repository.dart';
import 'package:wafa_architect_ai/features/workspace/domain/workspace_models.dart';
import 'package:wafa_architect_ai/features/workspace/domain/worktree_models.dart';
import 'package:wafa_architect_ai/features/workspace/presentation/worktree_manager_dialog.dart';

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

class _FakeProjectRepository implements ProjectRepository {
  @override
  Future<Either<Failure, ProjectTree>> openProject({
    required String sessionId,
    required String projectPath,
    bool createIfMissing = false,
  }) async =>
      Right(ProjectTree(
        activeProjectPath: projectPath,
        files: const ['pubspec.yaml', 'lib/main.dart'],
      ));

  @override
  Future<Either<Failure, ProjectTree>> loadProjectTree(String rootPath) async =>
      Right(ProjectTree(
        activeProjectPath: rootPath,
        files: const ['pubspec.yaml', 'lib/main.dart'],
      ));

  @override
  Future<Either<Failure, String>> readProjectFile(
    String rootPath,
    String relativePath,
  ) async =>
      const Right('');

  @override
  Future<Either<Failure, ProjectBackendInfo>> loadBackendInfo(
    String rootPath,
  ) async =>
      Right(ProjectBackendInfo(
        activeProjectPath: rootPath,
        detectedBackends: const [],
      ));
}

void main() {
  group('RemoteWorktreeRepository', () {
    late Dio dio;
    late _FakeAdapter adapter;

    setUp(() {
      dio = Dio(BaseOptions(baseUrl: 'http://localhost:3333'));
      adapter = _FakeAdapter((options) async {
        switch ((options.method, options.path)) {
          case ('GET', '/api/worktrees'):
            return _json(
              '{"worktrees":['
              '{"worktreePath":"/Users/me/proj","branch":"main","head":"de5e80c1234","isMain":true},'
              '{"worktreePath":"/Users/me/.proj-worktrees/ssl","branch":"feat/ssl","head":"91a4c12abcd","isMain":false}'
              ']}',
            );
          case ('POST', '/api/worktrees'):
            return _json(
              '{"ok":true,"worktreePath":"/Users/me/.proj-worktrees/ssl","branchName":"feat/ssl","baseBranch":"main"}',
            );
          case ('POST', '/api/worktrees/merge'):
            return _json(
              '{"ok":true,"mergedInto":"main","removedWorktree":"/Users/me/.proj-worktrees/ssl"}',
            );
          case ('DELETE', '/api/worktrees'):
            return _json(
              '{"ok":true,"removedWorktree":"/Users/me/.proj-worktrees/ssl"}',
            );
          default:
            return _json('{"error":"not found"}', 404);
        }
      });
      dio.httpClientAdapter = adapter;
    });

    test('listWorktrees parses entries and sends root query', () async {
      final repo = RemoteWorktreeRepository(dio: dio);
      final result = await repo.listWorktrees('/Users/me/proj');
      final worktrees = result.fold((_) => null, (w) => w)!;
      expect(worktrees, hasLength(2));
      expect(worktrees.first.isMain, isTrue);
      expect(worktrees.first.branch, 'main');
      expect(worktrees.first.shortHead, 'de5e80c');
      expect(worktrees.last.branchLabel, 'feat/ssl');
      expect(adapter.lastRequest!.queryParameters['root'], '/Users/me/proj');
    });

    test('createWorktree posts projectPath, featureName and baseBranch',
        () async {
      final repo = RemoteWorktreeRepository(dio: dio);
      final result = await repo.createWorktree(
        projectPath: '/Users/me/proj',
        featureName: 'ssl',
        baseBranch: 'main',
      );
      expect(result.isRight, isTrue);
      final body = adapter.lastRequest!.data as Map<String, dynamic>;
      expect(body['projectPath'], '/Users/me/proj');
      expect(body['featureName'], 'ssl');
      expect(body['baseBranch'], 'main');
    });

    test('mergeWorktree posts the merge payload', () async {
      final repo = RemoteWorktreeRepository(dio: dio);
      final result = await repo.mergeWorktree(
        projectPath: '/Users/me/proj',
        worktreePath: '/Users/me/.proj-worktrees/ssl',
        branchName: 'feat/ssl',
        targetBranch: 'main',
        deleteBranchAfterMerge: true,
      );
      final merged = result.fold((_) => null, (m) => m)!;
      expect(merged.mergedInto, 'main');
      final body = adapter.lastRequest!.data as Map<String, dynamic>;
      expect(body['worktreePath'], '/Users/me/.proj-worktrees/ssl');
      expect(body['branchName'], 'feat/ssl');
      expect(body['targetBranch'], 'main');
      expect(body['deleteBranchAfterMerge'], isTrue);
    });

    test('removeWorktree DELETEs with the project and worktree paths', () async {
      final repo = RemoteWorktreeRepository(dio: dio);
      final result = await repo.removeWorktree(
        projectPath: '/Users/me/proj',
        worktreePath: '/Users/me/.proj-worktrees/ssl',
      );
      expect(result.isRight, isTrue);
      expect(adapter.lastRequest!.method, 'DELETE');
      final body = adapter.lastRequest!.data as Map<String, dynamic>;
      expect(body['worktreePath'], '/Users/me/.proj-worktrees/ssl');
    });

    test('rejects path traversal / bad feature slugs without an HTTP call',
        () async {
      final repo = RemoteWorktreeRepository(dio: dio);
      adapter.lastRequest = null;

      final traversal = await repo.listWorktrees('/Users/me/../etc');
      expect(traversal.isLeft, isTrue);
      expect(traversal.fold((f) => f.code, (_) => null), 'UNSAFE_PATH');

      final badMerge = await repo.mergeWorktree(
        projectPath: '/Users/me/proj',
        worktreePath: '/Users/me/../secret',
        branchName: 'feat/x',
        targetBranch: 'main',
      );
      expect(badMerge.fold((f) => f.code, (_) => null), 'UNSAFE_PATH');

      final badName = await repo.createWorktree(
        projectPath: '/Users/me/proj',
        featureName: '../escape',
        baseBranch: 'main',
      );
      expect(badName.fold((f) => f.code, (_) => null), 'UNSAFE_FEATURE_NAME');

      expect(adapter.lastRequest, isNull);
    });
  });

  test('MockWorktreeRepository supports the full create/merge/remove flow',
      () async {
    final repo = MockWorktreeRepository();

    final seeded = (await repo.listWorktrees('/Users/me/proj'))
        .fold((_) => null, (w) => w)!;
    expect(seeded, hasLength(1));
    expect(seeded.first.isMain, isTrue);

    final created = (await repo.createWorktree(
      projectPath: '/Users/me/proj',
      featureName: 'ssl',
      baseBranch: 'main',
    ))
        .fold((_) => null, (c) => c)!;
    expect(created.branchName, 'feat/ssl');
    expect(created.worktreePath, '/Users/me/.proj-worktrees/ssl');

    final afterCreate = (await repo.listWorktrees('/Users/me/proj'))
        .fold((_) => null, (w) => w)!;
    expect(afterCreate, hasLength(2));

    await repo.mergeWorktree(
      projectPath: '/Users/me/proj',
      worktreePath: created.worktreePath,
      branchName: created.branchName,
      targetBranch: 'main',
    );
    final afterMerge = (await repo.listWorktrees('/Users/me/proj'))
        .fold((_) => null, (w) => w)!;
    expect(afterMerge, hasLength(1));
  });

  test('WorktreeController loads, creates and merges against the project path',
      () async {
    final container = ProviderContainer(
      overrides: [
        agentRepositoryProvider.overrideWithValue(const MockAgentRepository()),
        workspaceRepositoryProvider.overrideWithValue(
          const MockWorkspaceRepository(),
        ),
        projectRepositoryProvider.overrideWithValue(_FakeProjectRepository()),
        worktreeRepositoryProvider.overrideWithValue(MockWorktreeRepository()),
      ],
    );
    addTearDown(container.dispose);

    await container
        .read(workspaceControllerProvider.notifier)
        .openProjectAtPath('/Users/me/proj');
    container.read(worktreeControllerProvider);
    await Future<void>.delayed(Duration.zero);

    var state = container.read(worktreeControllerProvider);
    expect(state.projectPath, '/Users/me/proj');
    expect(state.worktrees.any((w) => w.isMain), isTrue);

    final ok = await container
        .read(worktreeControllerProvider.notifier)
        .createFeatureWorktree(featureName: 'ssl', baseBranch: 'main');
    expect(ok, isTrue);
    await Future<void>.delayed(Duration.zero);

    state = container.read(worktreeControllerProvider);
    expect(state.featureCount, 1);
    final feature = state.worktrees.firstWhere((w) => !w.isMain);

    final merged = await container
        .read(worktreeControllerProvider.notifier)
        .mergeWorktree(feature);
    expect(merged, isTrue);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(worktreeControllerProvider).featureCount, 0);
  });

  testWidgets('WorktreeManagerDialog lists worktrees with merge & cleanup',
      (tester) async {
    final repo = MockWorktreeRepository(
      seed: const [
        WorktreeInfo(
          worktreePath: '/Users/me/proj',
          branch: 'main',
          head: 'de5e80c',
          isMain: true,
        ),
        WorktreeInfo(
          worktreePath: '/Users/me/.proj-worktrees/ssl',
          branch: 'feat/ssl',
          head: '91a4c12',
          isMain: false,
        ),
      ],
    );
    final container = ProviderContainer(
      overrides: [
        agentRepositoryProvider.overrideWithValue(const MockAgentRepository()),
        workspaceRepositoryProvider.overrideWithValue(
          const MockWorkspaceRepository(),
        ),
        worktreeRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: buildWafaTheme(),
          home: const Scaffold(body: WorktreeManagerDialog()),
        ),
      ),
    );
    await container
        .read(worktreeControllerProvider.notifier)
        .load('/Users/me/proj');
    await tester.pumpAndSettle();

    expect(find.text('Git Worktrees'), findsOneWidget);
    expect(find.text('feat/ssl'), findsOneWidget);
    expect(find.text('main'), findsWidgets);
    expect(find.text('Merge & Cleanup'), findsOneWidget);
    expect(find.text('New Feature Worktree'), findsOneWidget);
    container.dispose();
  });
}
