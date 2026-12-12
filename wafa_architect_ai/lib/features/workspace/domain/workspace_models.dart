import 'package:flutter/foundation.dart';

enum FileNodeType { folder, file }

enum FileStatusFlag { none, added, modified }

@immutable
class FileNode {
  const FileNode({
    required this.id,
    required this.name,
    required this.path,
    required this.type,
    this.language,
    this.content,
    this.statusFlag = FileStatusFlag.none,
    this.children = const [],
  });

  final String id;
  final String name;
  final String path;
  final FileNodeType type;
  final String? language;
  final String? content;
  final FileStatusFlag statusFlag;
  final List<FileNode> children;

  bool get isFolder => type == FileNodeType.folder;

  FileNode copyWith({
    String? id,
    String? name,
    String? path,
    FileNodeType? type,
    String? language,
    String? content,
    FileStatusFlag? statusFlag,
    List<FileNode>? children,
  }) {
    return FileNode(
      id: id ?? this.id,
      name: name ?? this.name,
      path: path ?? this.path,
      type: type ?? this.type,
      language: language ?? this.language,
      content: content ?? this.content,
      statusFlag: statusFlag ?? this.statusFlag,
      children: children ?? this.children,
    );
  }
}

@immutable
class WorkspaceProject {
  const WorkspaceProject({
    required this.id,
    required this.name,
    required this.rootPath,
    required this.stack,
    required this.description,
    required this.files,
    this.isLocalDisk = false,
  });

  final String id;
  final String name;
  final String rootPath;
  final List<String> stack;
  final String description;
  final List<FileNode> files;
  final bool isLocalDisk;

  WorkspaceProject copyWith({
    String? id,
    String? name,
    String? rootPath,
    List<String>? stack,
    String? description,
    List<FileNode>? files,
    bool? isLocalDisk,
  }) {
    return WorkspaceProject(
      id: id ?? this.id,
      name: name ?? this.name,
      rootPath: rootPath ?? this.rootPath,
      stack: stack ?? this.stack,
      description: description ?? this.description,
      files: files ?? this.files,
      isLocalDisk: isLocalDisk ?? this.isLocalDisk,
    );
  }
}

@immutable
class OpenFileTab {
  const OpenFileTab({
    required this.workspaceId,
    required this.path,
    required this.name,
    required this.language,
    this.modified = false,
  });

  final String workspaceId;
  final String path;
  final String name;
  final String language;
  final bool modified;

  OpenFileTab copyWith({
    String? workspaceId,
    String? path,
    String? name,
    String? language,
    bool? modified,
  }) {
    return OpenFileTab(
      workspaceId: workspaceId ?? this.workspaceId,
      path: path ?? this.path,
      name: name ?? this.name,
      language: language ?? this.language,
      modified: modified ?? this.modified,
    );
  }
}

/// A detected backend/data source for the active global project.
@immutable
class DetectedBackend {
  const DetectedBackend({
    required this.type,
    required this.framework,
    this.endpoint,
    this.envKeysFound = const [],
    this.hasLiveReadAccess = false,
  });

  final String type;
  final String framework;
  final String? endpoint;
  final List<String> envKeysFound;
  final bool hasLiveReadAccess;

  String get label => framework.isNotEmpty ? framework : type;
}

/// Result of `GET /api/project/backend-info?root=...`.
@immutable
class ProjectBackendInfo {
  const ProjectBackendInfo({
    required this.activeProjectPath,
    required this.detectedBackends,
  });

  final String activeProjectPath;
  final List<DetectedBackend> detectedBackends;
}

/// Result of `POST /api/project/open` and `GET /api/project/tree?root=...`.
@immutable
class ProjectTree {
  const ProjectTree({
    required this.activeProjectPath,
    required this.files,
  });

  final String activeProjectPath;
  final List<String> files;
}

/// Tree manipulation helpers.
abstract final class WorkspaceTreeUtils {
  static List<FileNode> flattenFiles(List<FileNode> nodes) {
    final result = <FileNode>[];
    void walk(List<FileNode> list) {
      for (final node in list) {
        if (!node.isFolder) {
          result.add(node);
        }
        if (node.children.isNotEmpty) {
          walk(node.children);
        }
      }
    }

    walk(nodes);
    return result;
  }

  static FileNode? findFileByPath(List<FileNode> nodes, String targetPath) {
    final normalized = targetPath.replaceFirst(RegExp(r'^/+'), '');
    for (final node in nodes) {
      if (!node.isFolder &&
          node.path.replaceFirst(RegExp(r'^/+'), '') == normalized) {
        return node;
      }
      if (node.children.isNotEmpty) {
        final found = findFileByPath(node.children, normalized);
        if (found != null) return found;
      }
    }
    return null;
  }

  static List<FileNode> upsertFileInTree(
    List<FileNode> nodes,
    String filePath,
    String content,
    String language, {
    FileStatusFlag statusFlag = FileStatusFlag.added,
    bool deferContent = false,
  }) {
    final cleanPath = filePath.replaceFirst(RegExp(r'^/+'), '');
    final segments =
        cleanPath.split('/').where((s) => s.isNotEmpty).toList(growable: false);
    if (segments.isEmpty) return nodes;

    List<FileNode> insertAt(List<FileNode> list, int depth, String prefix) {
      final name = segments[depth];
      final currentPath = prefix.isNotEmpty ? '$prefix/$name' : name;
      final isLeaf = depth == segments.length - 1;
      final existingIdx = list.indexWhere((n) => n.name == name);

      if (isLeaf) {
        final nextLeaf = FileNode(
          id: 'file:$currentPath',
          name: name,
          path: currentPath,
          type: FileNodeType.file,
          language: language,
          content: deferContent ? null : content,
          statusFlag: statusFlag,
        );
        if (existingIdx >= 0) {
          final clone = [...list];
          clone[existingIdx] = nextLeaf;
          return clone;
        }
        return [...list, nextLeaf]..sort(sortNodes);
      }

      if (existingIdx >= 0 && list[existingIdx].isFolder) {
        final clone = [...list];
        clone[existingIdx] = clone[existingIdx].copyWith(
          children: insertAt(clone[existingIdx].children, depth + 1, currentPath),
        );
        return clone;
      }

      final newFolder = FileNode(
        id: 'folder:$currentPath',
        name: name,
        path: currentPath,
        type: FileNodeType.folder,
        children: insertAt(const [], depth + 1, currentPath),
      );
      return [...list, newFolder]..sort(sortNodes);
    }

    return insertAt(nodes, 0, '');
  }

  static int sortNodes(FileNode a, FileNode b) {
    if (a.isFolder != b.isFolder) {
      return a.isFolder ? -1 : 1;
    }
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  }

  static String inferLanguage(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.dart')) return 'dart';
    if (lower.endsWith('.ts') || lower.endsWith('.tsx')) return 'typescript';
    if (lower.endsWith('.js') || lower.endsWith('.jsx')) return 'javascript';
    if (lower.endsWith('.yaml') || lower.endsWith('.yml')) return 'yaml';
    if (lower.endsWith('.json')) return 'json';
    if (lower.endsWith('.md')) return 'markdown';
    if (lower.endsWith('.sql')) return 'sql';
    if (lower.endsWith('.swift')) return 'swift';
    if (lower.endsWith('.sh') || lower.endsWith('.zsh')) return 'bash';
    return 'plaintext';
  }

  /// Builds a deferred (content-free) file tree from a flat list of relative paths.
  static List<FileNode> buildTreeFromPaths(List<String> paths) {
    var tree = const <FileNode>[];
    for (final relPath in paths) {
      tree = upsertFileInTree(
        tree,
        relPath,
        '',
        inferLanguage(relPath),
        statusFlag: FileStatusFlag.none,
        deferContent: true,
      );
    }
    return tree;
  }

  /// Heuristically infers the project stack from a flat list of relative paths.
  static List<String> inferStackFromPaths(List<String> filePaths) {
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
    return stack.isEmpty ? const ['Project'] : stack;
  }

  /// Rejects absolute paths, null bytes, and `..` traversal segments.
  static bool isSafeRelativePath(String path) {
    if (path.trim().isEmpty || path.contains('\u0000')) return false;
    final normalized = path.replaceAll('\\', '/');
    if (normalized.startsWith('/')) return false;
    final segments = normalized.split('/');
    return !segments.contains('..');
  }
}
