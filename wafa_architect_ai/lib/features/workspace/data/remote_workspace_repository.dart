import 'package:dio/dio.dart';

import '../../../core/network/api_endpoints.dart';
import '../domain/workspace_models.dart';
import '../domain/workspace_repository.dart';

/// `Dio`-backed [WorkspaceRepository] reading projects and file contents from
/// `GET /api/workspaces` and `GET /api/workspaces/:project/file?path=...`.
class RemoteWorkspaceRepository implements WorkspaceRepository {
  RemoteWorkspaceRepository({required this._dio});

  final Dio _dio;

  @override
  Future<List<WorkspaceProject>> loadWorkspaces() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.workspaces);
      if (response.statusCode != 200 || response.data is! Map<String, dynamic>) {
        return const [];
      }

      final body = response.data as Map<String, dynamic>;
      final rawProjects = body[ApiEndpoints.keyProjects];
      if (rawProjects is! List<dynamic>) return const [];

      final projects = <WorkspaceProject>[];
      for (final item in rawProjects) {
        if (item is! Map<String, dynamic>) continue;
        final name = item[ApiEndpoints.keyName] as String?;
        if (name == null || name.isEmpty) continue;

        final rawFiles =
            item[ApiEndpoints.keyFiles] as List<dynamic>? ?? const [];
        final filePaths =
            rawFiles.whereType<String>().toList(growable: false);

        var tree = const <FileNode>[];
        for (final relPath in filePaths) {
          tree = WorkspaceTreeUtils.upsertFileInTree(
            tree,
            relPath,
            '',
            WorkspaceTreeUtils.inferLanguage(relPath),
            statusFlag: FileStatusFlag.none,
            deferContent: true,
          );
        }

        projects.add(
          WorkspaceProject(
            id: name,
            name: name,
            rootPath: 'workspaces/$name',
            stack: _inferStack(filePaths),
            description: 'Remote workspace project ($name)',
            files: tree,
            isLocalDisk: false,
          ),
        );
      }

      return projects;
    } on DioException {
      return const [];
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<String?> readFileContent(
    WorkspaceProject workspace,
    String filePath,
  ) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.workspaceFile(workspace.name),
        queryParameters: {ApiEndpoints.keyPath: filePath},
      );
      if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
        final body = response.data as Map<String, dynamic>;
        return body[ApiEndpoints.keyContent] as String?;
      }
      return null;
    } on DioException {
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Stream<void> watchChanges() => const Stream<void>.empty();

  List<String> _inferStack(List<String> filePaths) {
    final stack = <String>[];
    final hasPubspec = filePaths.any((f) => f == 'pubspec.yaml');
    final hasPackageJson = filePaths.any((f) => f == 'package.json');
    final hasNext = filePaths.any(
      (f) => f.startsWith('next.config') || f.contains('src/app/layout.tsx'),
    );
    final hasSupabase = filePaths.any((f) => f.startsWith('supabase/'));

    if (hasPubspec) {
      stack.addAll(['Flutter', 'Dart']);
    }
    if (hasNext) {
      stack.add('Next.js');
    } else if (hasPackageJson) {
      stack.add('Node.js');
    }
    if (hasSupabase) {
      stack.add('Supabase');
    }
    return stack.isEmpty ? const ['Workspace'] : stack;
  }
}
