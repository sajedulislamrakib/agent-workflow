import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../engine/application/engine_controller.dart';
import '../../shell/application/layout_controller.dart';
import '../data/remote_workspace_repository.dart';
import '../domain/workspace_models.dart';
import '../domain/workspace_repository.dart';

final workspaceRepositoryProvider = Provider<WorkspaceRepository>((ref) {
  final endpoint = ref.watch(modelContextProvider.select((c) => c.endpoint));
  final dio = DioClientFactory.create(
    baseUrl: endpoint,
    connectTimeout: ApiEndpoints.connectTimeout,
    receiveTimeout: ApiEndpoints.receiveTimeout,
  );
  ref.onDispose(dio.close);
  return RemoteWorkspaceRepository(dio: dio);
});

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
  });

  final List<WorkspaceProject> workspaces;
  final String activeWorkspaceId;
  final List<OpenFileTab> openTabs;
  final String? activeTabPath;
  final bool wrapLines;
  final double codeFontSize;
  final Set<String> expandedFolders;
  final bool isLoaded;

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
  }) {
    return WorkspaceState(
      workspaces: workspaces ?? this.workspaces,
      activeWorkspaceId: activeWorkspaceId ?? this.activeWorkspaceId,
      openTabs: openTabs ?? this.openTabs,
      activeTabPath:
          clearActiveTab ? null : (activeTabPath ?? this.activeTabPath),
      wrapLines: wrapLines ?? this.wrapLines,
      codeFontSize: (codeFontSize ?? this.codeFontSize).clamp(11, 18),
      expandedFolders: expandedFolders ?? this.expandedFolders,
      isLoaded: isLoaded ?? this.isLoaded,
    );
  }
}

final workspaceControllerProvider =
    NotifierProvider<WorkspaceController, WorkspaceState>(
        WorkspaceController.new);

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
    final ws = state.workspaces.where((w) => w.id == workspaceId).firstOrNull ??
        state.activeWorkspace;
    if (ws == null) return;

    var fileNode = WorkspaceTreeUtils.findFileByPath(ws.files, filePath);
    if (fileNode == null || fileNode.content == null) {
      final loadedContent = await ref
          .read(workspaceRepositoryProvider)
          .readFileContent(ws, filePath);
      if (loadedContent != null) {
        _cacheFileContent(ws.id, filePath, loadedContent);
        fileNode = (fileNode ??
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
    final exists = state.openTabs
        .any((t) => t.workspaceId == ws.id && t.path == filePath);

    final nextTabs = exists
        ? state.openTabs
        : [
            ...state.openTabs,
            OpenFileTab(
              workspaceId: ws.id,
              path: filePath,
              name: fileName,
              language: lang,
              modified: (fileNode?.statusFlag ?? FileStatusFlag.none) !=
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
                statusFlag: WorkspaceTreeUtils.findFileByPath(ws.files, filePath)
                        ?.statusFlag ??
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
    final next =
        state.openTabs.where((t) => t.path != path).toList(growable: false);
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
