import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../domain/workspace_models.dart';
import '../domain/workspace_repository.dart';
import 'mock_workspace_repository.dart';

/// `dart:io` implementation reading and watching the local `workspaces/` folder.
/// Falls back cleanly to [MockWorkspaceRepository] if the folder does not exist yet.
class LocalWorkspaceRepository implements WorkspaceRepository {
  LocalWorkspaceRepository({
    String? rootPath,
    this.fallback = const MockWorkspaceRepository(),
  }) : _explicitRoot = rootPath;

  final String? _explicitRoot;
  final MockWorkspaceRepository fallback;

  static const Set<String> _ignoredEntries = {
    '.git',
    '.dart_tool',
    'build',
    'node_modules',
    '.idea',
    '.vscode',
    '.DS_Store',
    'Pods',
  };

  Directory _resolveWorkspacesDir() {
    if (_explicitRoot != null && _explicitRoot.isNotEmpty) {
      return Directory(_explicitRoot);
    }
    final localDir = Directory(p.join(Directory.current.path, 'workspaces'));
    if (localDir.existsSync()) {
      return localDir;
    }
    final home = Platform.environment['HOME'];
    if (home != null && home.isNotEmpty) {
      return Directory(p.join(home, 'workspaces'));
    }
    return localDir;
  }

  @override
  Future<List<WorkspaceProject>> loadWorkspaces() async {
    final rootDir = _resolveWorkspacesDir();
    if (!await rootDir.exists()) {
      return fallback.loadWorkspaces();
    }

    final subdirs = <Directory>[];
    await for (final entity in rootDir.list(followLinks: false)) {
      final name = p.basename(entity.path);
      if (entity is Directory &&
          !name.startsWith('.') &&
          !_ignoredEntries.contains(name)) {
        subdirs.add(entity);
      }
    }

    if (subdirs.isEmpty) {
      return fallback.loadWorkspaces();
    }

    subdirs.sort(
      (a, b) =>
          p.basename(a.path).toLowerCase().compareTo(p.basename(b.path).toLowerCase()),
    );

    final projects = <WorkspaceProject>[];
    for (final dir in subdirs) {
      final wsName = p.basename(dir.path);
      final files = await _scanDirectory(dir, dir.path, depth: 0);
      projects.add(
        WorkspaceProject(
          id: 'local:$wsName',
          name: wsName,
          rootPath: dir.path,
          stack: _inferStack(dir),
          description: 'Local workspace at ${dir.path}',
          files: files,
          isLocalDisk: true,
        ),
      );
    }
    return projects;
  }

  Future<List<FileNode>> _scanDirectory(
    Directory dir,
    String wsRoot, {
    required int depth,
  }) async {
    if (depth > 8) return const [];
    final nodes = <FileNode>[];
    await for (final entity in dir.list(followLinks: false)) {
      final name = p.basename(entity.path);
      if (_ignoredEntries.contains(name)) continue;

      final relPath = p.relative(entity.path, from: wsRoot).replaceAll('\\', '/');
      if (entity is Directory) {
        final children = await _scanDirectory(entity, wsRoot, depth: depth + 1);
        nodes.add(
          FileNode(
            id: 'folder:$relPath',
            name: name,
            path: relPath,
            type: FileNodeType.folder,
            children: children,
          ),
        );
      } else if (entity is File) {
        nodes.add(
          FileNode(
            id: 'file:$relPath',
            name: name,
            path: relPath,
            type: FileNodeType.file,
            language: WorkspaceTreeUtils.inferLanguage(name),
          ),
        );
      }
    }

    nodes.sort(WorkspaceTreeUtils.sortNodes);
    return nodes;
  }

  List<String> _inferStack(Directory dir) {
    final stack = <String>[];
    if (File(p.join(dir.path, 'pubspec.yaml')).existsSync()) {
      stack.addAll(['Flutter', 'Dart']);
    } else if (File(p.join(dir.path, 'package.json')).existsSync()) {
      stack.add('Node.js');
    }
    if (Directory(p.join(dir.path, 'supabase')).existsSync()) {
      stack.add('Supabase');
    }
    return stack.isEmpty ? const ['Local'] : stack;
  }

  @override
  Future<String?> readFileContent(
    WorkspaceProject workspace,
    String filePath,
  ) async {
    if (!workspace.isLocalDisk) {
      return fallback.readFileContent(workspace, filePath);
    }
    final target = File(p.join(workspace.rootPath, filePath));
    if (!await target.exists()) return null;
    try {
      final stat = await target.stat();
      if (stat.size > 512 * 1024) {
        return '// File exceeds 512 KB preview limit (${stat.size} bytes).';
      }
      return await target.readAsString();
    } catch (_) {
      return '// Unable to read binary or restricted file.';
    }
  }

  @override
  Stream<void> watchChanges() {
    final rootDir = _resolveWorkspacesDir();
    if (!rootDir.existsSync()) {
      return const Stream<void>.empty();
    }
    return rootDir.watch(recursive: true).map((_) {});
  }
}
