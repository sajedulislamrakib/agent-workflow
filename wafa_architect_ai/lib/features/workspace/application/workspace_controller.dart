import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../core/error/either.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/platform/directory_picker.dart';
import '../../../core/widgets/wafa_toast.dart';
import '../../engine/application/engine_controller.dart';
import '../../sessions/application/sessions_controller.dart';
import '../../shell/application/layout_controller.dart';
import '../data/remote_project_repository.dart';
import '../data/local_workspace_repository.dart';
import '../domain/project_repository.dart';
import '../domain/workspace_models.dart';
import '../domain/workspace_repository.dart';

/// Local-disk workspace repository (`~/workspaces`): uninterrupted offline
/// exploration. Global projects still resolve through `projectRepositoryProvider`
/// (`POST /api/project/open`, `GET /api/project/tree`, ...).
final workspaceRepositoryProvider = Provider<WorkspaceRepository>((ref) {
  return LocalWorkspaceRepository();
});

/// Global `/api/project/*` repository (absolute paths, native selection).
final projectRepositoryProvider = Provider<ProjectRepository>((ref) {
  final endpoint = ref.watch(modelContextProvider.select((c) => c.endpoint));
  final dio = DioClientFactory.create(
    baseUrl: endpoint,
    connectTimeout: ApiEndpoints.connectTimeout,
    receiveTimeout: ApiEndpoints.receiveTimeout,
  );
  ref.onDispose(dio.close);
  return RemoteProjectRepository(dio: dio);
});

/// Native macOS directory picker (NSOpenPanel via method channel).
final directoryPickerProvider = Provider<DirectoryPicker>(
  (ref) => const DirectoryPicker(),
);

@immutable
class WorkspaceState {
  const WorkspaceState({
    this.workspaces = const [],
    this.activeWorkspaceId = '',
    this.openTabs = const [],
    this.activeTabPath,
    this.wrapLines = false,
    this.codeFontSize = 13,
    this.expandedFolders = const {'lib', 'src'},
    this.isLoaded = false,
    this.activeProjectPath,
    this.backendInfo,
    this.isOpeningProject = false,
  });

  final List<WorkspaceProject> workspaces;
  final String activeWorkspaceId;
  final List<OpenFileTab> openTabs;
  final String? activeTabPath;
  final bool wrapLines;
  final double codeFontSize;
  final Set<String> expandedFolders;
  final bool isLoaded;
  final String? activeProjectPath;
  final ProjectBackendInfo? backendInfo;
  final bool isOpeningProject;

  WorkspaceProject? get activeWorkspace {
    if (workspaces.isEmpty) return null;
    for (final w in workspaces) {
      if (w.id == activeWorkspaceId) return w;
    }
    return workspaces.first;
  }

  OpenFileTab? get activeTab {
    if (openTabs.isEmpty) return null;
    if (activeTabPath != null) {
      for (final t in openTabs) {
        if (t.path == activeTabPath) return t;
      }
    }
    return openTabs.first;
  }

  WorkspaceState copyWith({
    List<WorkspaceProject>? workspaces,
    String? activeWorkspaceId,
    List<OpenFileTab>? openTabs,
    String? activeTabPath,
    bool clearActiveTab = false,
    bool? wrapLines,
    double? codeFontSize,
    Set<String>? expandedFolders,
    bool? isLoaded,
    String? activeProjectPath,
    bool clearActiveProjectPath = false,
    ProjectBackendInfo? backendInfo,
    bool clearBackendInfo = false,
    bool? isOpeningProject,
  }) {
    return WorkspaceState(
      workspaces: workspaces ?? this.workspaces,
      activeWorkspaceId: activeWorkspaceId ?? this.activeWorkspaceId,
      openTabs: openTabs ?? this.openTabs,
      activeTabPath: clearActiveTab
          ? null
          : (activeTabPath ?? this.activeTabPath),
      wrapLines: wrapLines ?? this.wrapLines,
      codeFontSize: (codeFontSize ?? this.codeFontSize).clamp(11, 18),
      expandedFolders: expandedFolders ?? this.expandedFolders,
      isLoaded: isLoaded ?? this.isLoaded,
      activeProjectPath: clearActiveProjectPath
          ? null
          : (activeProjectPath ?? this.activeProjectPath),
      backendInfo: clearBackendInfo ? null : (backendInfo ?? this.backendInfo),
      isOpeningProject: isOpeningProject ?? this.isOpeningProject,
    );
  }
}

final workspaceControllerProvider =
    NotifierProvider<WorkspaceController, WorkspaceState>(
      WorkspaceController.new,
    );

class WorkspaceController extends Notifier<WorkspaceState> {
  StreamSubscription<void>? _watchSub;
  Timer? _debounceTimer;

  @override
  WorkspaceState build() {
    final repo = ref.watch(workspaceRepositoryProvider);

    ref.listen<EngineHealthState>(engineControllerProvider, (prev, next) {
      if (!(prev?.isConnected ?? false) && next.isConnected) {
        unawaited(refresh());
      }
    });

    // Thread hydration (`GET /api/sessions/:id` completed) re-anchors the
    // workspace to that session's `active_project_path`.
    ref.listen<SessionsState>(sessionsControllerProvider, (prev, next) {
      final justHydrated =
          prev?.loadingSessionId != null &&
          next.loadingSessionId == null &&
          next.sessionLoadError == null;
      final activeChanged = prev?.activeSessionId != next.activeSessionId;
      if (!justHydrated && !activeChanged) return;
      if (next.loadingSessionId != null) return;
      final path = next.activeSession?.projectPath ?? '';
      if (path.isEmpty || !path.startsWith('/')) return;
      if (activeChanged &&
          justHydrated == false &&
          prev?.activeSession?.projectPath == path) {
        return;
      }
      unawaited(syncSessionProject(path));
    });

    ref.onDispose(() {
      _watchSub?.cancel();
      _debounceTimer?.cancel();
    });

    Future.microtask(() async {
      await _loadInitial(repo);
      _watchSub = repo.watchChanges().listen((_) {
        _debounceTimer?.cancel();
        _debounceTimer = Timer(const Duration(milliseconds: 350), () {
          unawaited(refresh());
        });
      });
    });

    return const WorkspaceState();
  }

  Future<void> _loadInitial(WorkspaceRepository repo) async {
    final list = await repo.loadWorkspaces();
    final firstWs = list.isNotEmpty ? list.first : null;
    final defaultExpanded = <String>{
      ...state.expandedFolders,
      if (firstWs != null)
        for (final node in firstWs.files)
          if (node.isFolder) node.path,
    };

    state = state.copyWith(
      workspaces: list,
      activeWorkspaceId: firstWs?.id ?? '',
      expandedFolders: defaultExpanded,
      isLoaded: true,
    );
  }

  Future<void> refresh() async {
    final repo = ref.read(workspaceRepositoryProvider);
    final list = await repo.loadWorkspaces();
    final currentValid = list.any((w) => w.id == state.activeWorkspaceId);
    final nextActiveId = currentValid
        ? state.activeWorkspaceId
        : (list.isNotEmpty ? list.first.id : '');

    final nextExpanded = <String>{...state.expandedFolders};
    final activeWs = list.where((w) => w.id == nextActiveId).firstOrNull;
    if (activeWs != null) {
      for (final node in activeWs.files) {
        if (node.isFolder) nextExpanded.add(node.path);
      }
    }

    state = state.copyWith(
      workspaces: list,
      activeWorkspaceId: nextActiveId,
      expandedFolders: nextExpanded,
      isLoaded: true,
    );
  }

  /// Loads (and caches) the content of [filePath] in [workspace] on
  /// demand. Used by commands like ⌘⇧C (copy active file) that need the
  /// bytes even when the tree node is still deferred (`content == null`).
  /// Returns null when the file cannot be read; callers surface feedback.
  Future<String?> loadFileContent(
    WorkspaceProject workspace,
    String filePath,
  ) async {
    final cached =
        WorkspaceTreeUtils.findFileByPath(workspace.files, filePath)?.content;
    if (cached != null) return cached;
    final loaded = await _loadFileContent(workspace, filePath);
    if (loaded != null) _cacheFileContent(workspace.id, filePath, loaded);
    return loaded;
  }

  Future<String?> _loadFileContent(
    WorkspaceProject workspace,
    String filePath,
  ) async {
    final isGlobalProject =
        state.activeProjectPath != null &&
        workspace.rootPath == state.activeProjectPath;
    if (!isGlobalProject) {
      return ref
          .read(workspaceRepositoryProvider)
          .readFileContent(workspace, filePath);
    }
    if (!WorkspaceTreeUtils.isSafeRelativePath(filePath)) {
      ref
          .read(toastControllerProvider.notifier)
          .push('Blocked unsafe file path', WafaToastTone.error);
      return null;
    }
    final result = await ref
        .read(projectRepositoryProvider)
        .readProjectFile(workspace.rootPath, filePath);
    return result.fold((failure) {
      ref
          .read(toastControllerProvider.notifier)
          .push(failure.message, WafaToastTone.error);
      return null;
    }, (content) => content);
  }

  /// Opens (or initializes) an arbitrary absolute project path and loads its tree.
  Future<void> openProjectAtPath(
    String projectPath, {
    String sessionId = '',
    bool createIfMissing = false,
  }) async {
    final cleaned = projectPath.trim();
    if (cleaned.isEmpty) return;

    state = state.copyWith(isOpeningProject: true);
    final result = await ref
        .read(projectRepositoryProvider)
        .openProject(
          sessionId: sessionId,
          projectPath: cleaned,
          createIfMissing: createIfMissing,
        );

    switch (result) {
      case Left(:final value):
        state = state.copyWith(isOpeningProject: false);
        ref
            .read(toastControllerProvider.notifier)
            .push(value.message, WafaToastTone.error);
      case Right(:final value):
        _applyProjectTree(value);
        ref
            .read(toastControllerProvider.notifier)
            .push(
              'Opened ${p.basename(value.activeProjectPath)}',
              WafaToastTone.success,
            );
        unawaited(_loadBackendInfo(value.activeProjectPath));
    }
  }

  /// Re-fetches the tree and backend info for the current active project.
  Future<void> refreshProjectTree() async {
    final root = state.activeProjectPath;
    if (root == null || root.isEmpty) {
      await refresh();
      return;
    }
    final result = await ref
        .read(projectRepositoryProvider)
        .loadProjectTree(root);
    result.fold(
      (failure) => ref
          .read(toastControllerProvider.notifier)
          .push(failure.message, WafaToastTone.error),
      (tree) {
        _applyProjectTree(tree);
        unawaited(_loadBackendInfo(tree.activeProjectPath));
      },
    );
  }

  /// Syncs `activeProjectPath` from a hydrated session
  /// (`session.active_project_path`) and refreshes the right-hand file
  /// tree via `GET /api/project/tree`, keeping the exact project context
  /// when the conversation continues. Non-absolute paths (local session
  /// workspace ids) are ignored — no backend tree exists for them.
  Future<void> syncSessionProject(String projectPath) async {
    final cleaned = projectPath.trim();
    if (cleaned.isEmpty || !cleaned.startsWith('/')) return;
    final result = await ref
        .read(projectRepositoryProvider)
        .loadProjectTree(cleaned);
    result.fold(
      (failure) {
        state = state.copyWith(activeProjectPath: cleaned);
        ref
            .read(toastControllerProvider.notifier)
            .push(failure.message, WafaToastTone.error);
      },
      (tree) {
        _applyProjectTree(tree);
        unawaited(_loadBackendInfo(tree.activeProjectPath));
      },
    );
  }

  /// Reacts to an SSE `project_changed` event by re-anchoring the workspace.
  Future<void> applyProjectChanged(String projectPath) async {
    final cleaned = projectPath.trim();
    if (cleaned.isEmpty) return;
    final sessionId =
        ref.read(sessionsControllerProvider).activeSession?.id ?? '';
    await openProjectAtPath(cleaned, sessionId: sessionId);
  }

  void _applyProjectTree(ProjectTree tree) {
    final files = WorkspaceTreeUtils.buildTreeFromPaths(tree.files);
    final name = p.basename(tree.activeProjectPath);
    final project = WorkspaceProject(
      id: tree.activeProjectPath,
      name: name.isEmpty ? tree.activeProjectPath : name,
      rootPath: tree.activeProjectPath,
      stack: WorkspaceTreeUtils.inferStackFromPaths(tree.files),
      description: tree.activeProjectPath,
      files: files,
      isLocalDisk: false,
    );
    final expanded = <String>{
      ...state.expandedFolders,
      for (final node in files)
        if (node.isFolder) node.path,
    };
    state = state.copyWith(
      workspaces: [project],
      activeWorkspaceId: project.id,
      activeProjectPath: tree.activeProjectPath,
      openTabs: const [],
      clearActiveTab: true,
      expandedFolders: expanded,
      isLoaded: true,
      isOpeningProject: false,
    );
  }

  Future<void> _loadBackendInfo(String rootPath) async {
    final result = await ref
        .read(projectRepositoryProvider)
        .loadBackendInfo(rootPath);
    result.fold((_) {}, (info) {
      if (state.activeProjectPath == info.activeProjectPath) {
        state = state.copyWith(backendInfo: info);
      }
    });
  }

  void selectWorkspace(String id) {
    state = state.copyWith(activeWorkspaceId: id);
  }

  void toggleFolder(String path) {
    final next = Set<String>.from(state.expandedFolders);
    if (!next.add(path)) {
      next.remove(path);
    }
    state = state.copyWith(expandedFolders: next);
  }

  Future<void> openFile(String workspaceId, String filePath) async {
    final ws =
        state.workspaces.where((w) => w.id == workspaceId).firstOrNull ??
        state.activeWorkspace;
    if (ws == null) return;

    var fileNode = WorkspaceTreeUtils.findFileByPath(ws.files, filePath);
    if (fileNode == null || fileNode.content == null) {
      final loadedContent = await _loadFileContent(ws, filePath);
      if (loadedContent != null) {
        _cacheFileContent(ws.id, filePath, loadedContent);
        fileNode =
            (fileNode ??
                    FileNode(
                      id: 'file:$filePath',
                      name: filePath.split('/').last,
                      path: filePath,
                      type: FileNodeType.file,
                      language: WorkspaceTreeUtils.inferLanguage(filePath),
                    ))
                .copyWith(content: loadedContent);
      }
    }

    final fileName = fileNode?.name ?? filePath.split('/').last;
    final lang =
        fileNode?.language ?? WorkspaceTreeUtils.inferLanguage(fileName);
    final exists = state.openTabs.any(
      (t) => t.workspaceId == ws.id && t.path == filePath,
    );

    final nextTabs = exists
        ? state.openTabs
        : [
            ...state.openTabs,
            OpenFileTab(
              workspaceId: ws.id,
              path: filePath,
              name: fileName,
              language: lang,
              modified:
                  (fileNode?.statusFlag ?? FileStatusFlag.none) !=
                  FileStatusFlag.none,
            ),
          ];

    state = state.copyWith(
      activeWorkspaceId: ws.id,
      openTabs: nextTabs,
      activeTabPath: filePath,
    );
  }

  void _cacheFileContent(String workspaceId, String filePath, String content) {
    state = state.copyWith(
      workspaces: [
        for (final ws in state.workspaces)
          if (ws.id == workspaceId)
            ws.copyWith(
              files: WorkspaceTreeUtils.upsertFileInTree(
                ws.files,
                filePath,
                content,
                WorkspaceTreeUtils.inferLanguage(filePath),
                statusFlag:
                    WorkspaceTreeUtils.findFileByPath(
                      ws.files,
                      filePath,
                    )?.statusFlag ??
                    FileStatusFlag.none,
              ),
            )
          else
            ws,
      ],
    );
  }

  void selectTab(String path) {
    state = state.copyWith(activeTabPath: path);
  }

  void closeTab(String path) {
    final next = state.openTabs
        .where((t) => t.path != path)
        .toList(growable: false);
    final nextActive = state.activeTabPath == path
        ? (next.isNotEmpty ? next.last.path : null)
        : state.activeTabPath;
    state = state.copyWith(
      openTabs: next,
      activeTabPath: nextActive,
      clearActiveTab: nextActive == null,
    );
  }

  void toggleWrapLines() {
    state = state.copyWith(wrapLines: !state.wrapLines);
  }

  void changeFontSize(double delta) {
    state = state.copyWith(codeFontSize: state.codeFontSize + delta);
  }

  void markFileWritten(
    String workspaceId,
    String filePath,
    String content,
    String language,
  ) {
    state = state.copyWith(
      workspaces: [
        for (final ws in state.workspaces)
          if (ws.id == workspaceId)
            ws.copyWith(
              files: WorkspaceTreeUtils.upsertFileInTree(
                ws.files,
                filePath,
                content,
                language,
                statusFlag: FileStatusFlag.modified,
              ),
            )
          else
            ws,
      ],
    );
  }
}
