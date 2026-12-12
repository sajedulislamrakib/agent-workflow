import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/widgets/wafa_toast.dart';
import '../../engine/domain/agent_repository.dart';
import '../../shell/application/layout_controller.dart';
import '../data/remote_worktree_repository.dart';
import '../domain/worktree_models.dart';
import '../domain/worktree_repository.dart';
import 'workspace_controller.dart';

/// The trimmed absolute path of the active project (empty when none).
final worktreeProjectPathProvider = Provider<String>((ref) {
  final path =
      ref.watch(workspaceControllerProvider.select((s) => s.activeProjectPath));
  return (path ?? '').trim();
});

final worktreeRepositoryProvider = Provider<WorktreeRepository>((ref) {
  final endpoint = ref.watch(modelContextProvider.select((c) => c.endpoint));
  final dio = DioClientFactory.create(
    baseUrl: endpoint,
    connectTimeout: ApiEndpoints.connectTimeout,
    receiveTimeout: ApiEndpoints.receiveTimeout,
  );
  ref.onDispose(dio.close);
  return RemoteWorktreeRepository(dio: dio);
});

@immutable
class WorktreeState {
  const WorktreeState({
    this.worktrees = const [],
    this.projectPath,
    this.isLoading = false,
    this.isBusy = false,
    this.hasLoaded = false,
  });

  final List<WorktreeInfo> worktrees;
  final String? projectPath;
  final bool isLoading;
  final bool isBusy;
  final bool hasLoaded;

  int get featureCount => worktrees.where((w) => !w.isMain).length;

  WorktreeState copyWith({
    List<WorktreeInfo>? worktrees,
    String? projectPath,
    bool clearProjectPath = false,
    bool? isLoading,
    bool? isBusy,
    bool? hasLoaded,
  }) {
    return WorktreeState(
      worktrees: worktrees ?? this.worktrees,
      projectPath: clearProjectPath ? null : (projectPath ?? this.projectPath),
      isLoading: isLoading ?? this.isLoading,
      isBusy: isBusy ?? this.isBusy,
      hasLoaded: hasLoaded ?? this.hasLoaded,
    );
  }
}

final worktreeControllerProvider =
    NotifierProvider<WorktreeController, WorktreeState>(WorktreeController.new);

/// Owns the active worktree list for the current project and every
/// create/merge/remove flow, binding an [AgentCancellationToken] to the
/// long-running operations so they can be aborted on dispose.
class WorktreeController extends Notifier<WorktreeState> {
  AgentCancellationToken? _activeOp;
  bool _disposed = false;

  @override
  WorktreeState build() {
    ref.onDispose(() {
      _disposed = true;
      _activeOp?.cancel();
    });

    ref.listen<String?>(
      workspaceControllerProvider.select((s) => s.activeProjectPath),
      (prev, next) {
        final path = (next ?? '').trim();
        if (path == (prev ?? '').trim()) return;
        Future<void>.microtask(() {
          if (_disposed) return;
          if (path.isEmpty) {
            state = const WorktreeState();
          } else {
            unawaited(load(path));
          }
        });
      },
      fireImmediately: true,
    );

    return const WorktreeState();
  }

  /// Fetches the active worktrees for [projectPath] (`GET /api/worktrees`).
  Future<void> load(String projectPath) async {
    if (_disposed) return;
    state = state.copyWith(isLoading: true, projectPath: projectPath);
    final result =
        await ref.read(worktreeRepositoryProvider).listWorktrees(projectPath);
    if (_disposed) return;
    result.fold(
      (_) => state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        worktrees: const [],
      ),
      (list) => state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        projectPath: projectPath,
        worktrees: list,
      ),
    );
  }

  /// Re-fetches worktrees for the currently anchored project.
  Future<void> refresh() async {
    final path = state.projectPath ?? _currentProjectPath();
    if (path == null || path.isEmpty) return;
    await load(path);
  }

  /// Creates an isolated feature worktree (`POST /api/worktrees`).
  Future<bool> createFeatureWorktree({
    required String featureName,
    String baseBranch = 'main',
  }) async {
    final path = _currentProjectPath();
    if (path == null) {
      _toast('Open a project before creating a worktree', WafaToastTone.error);
      return false;
    }
    final token = AgentCancellationToken();
    _activeOp = token;
    state = state.copyWith(isBusy: true);

    final result =
        await ref.read(worktreeRepositoryProvider).createWorktree(
              projectPath: path,
              featureName: featureName,
              baseBranch: baseBranch,
              cancelToken: token,
            );
    if (_disposed) return false;
    state = state.copyWith(isBusy: false);
    return result.fold(
      (failure) {
        _toast(failure.message, WafaToastTone.error);
        return false;
      },
      (created) {
        _toast(
          'Created worktree ${created.branchName} from ${created.baseBranch}',
          WafaToastTone.success,
        );
        unawaited(load(path));
        return true;
      },
    );
  }

  /// Merges a feature branch and cleans up (`POST /api/worktrees/merge`).
  Future<bool> mergeWorktree(
    WorktreeInfo worktree, {
    String targetBranch = 'main',
    bool deleteBranchAfterMerge = true,
  }) async {
    final path = _currentProjectPath();
    if (path == null) {
      _toast('Open a project before merging a worktree', WafaToastTone.error);
      return false;
    }
    final token = AgentCancellationToken();
    _activeOp = token;
    state = state.copyWith(isBusy: true);

    final result =
        await ref.read(worktreeRepositoryProvider).mergeWorktree(
              projectPath: path,
              worktreePath: worktree.worktreePath,
              branchName: worktree.branchLabel,
              targetBranch: targetBranch,
              deleteBranchAfterMerge: deleteBranchAfterMerge,
              cancelToken: token,
            );
    if (_disposed) return false;
    state = state.copyWith(isBusy: false);
    return result.fold(
      (failure) {
        _toast(failure.message, WafaToastTone.error);
        return false;
      },
      (merged) {
        _toast(
          'Merged ${worktree.branchLabel} into ${merged.mergedInto}',
          WafaToastTone.success,
        );
        unawaited(load(path));
        return true;
      },
    );
  }

  /// Discards a worktree without merging (`DELETE /api/worktrees`).
  Future<bool> removeWorktree(WorktreeInfo worktree) async {
    final path = _currentProjectPath();
    if (path == null) {
      _toast('Open a project before removing a worktree', WafaToastTone.error);
      return false;
    }
    final token = AgentCancellationToken();
    _activeOp = token;
    state = state.copyWith(isBusy: true);

    final result =
        await ref.read(worktreeRepositoryProvider).removeWorktree(
              projectPath: path,
              worktreePath: worktree.worktreePath,
              cancelToken: token,
            );
    if (_disposed) return false;
    state = state.copyWith(isBusy: false);
    return result.fold(
      (failure) {
        _toast(failure.message, WafaToastTone.error);
        return false;
      },
      (removed) {
        _toast(
          'Discarded worktree ${worktree.branchLabel}',
          WafaToastTone.success,
        );
        unawaited(load(path));
        return true;
      },
    );
  }

  /// Cancels any in-flight worktree operation (e.g. on `Esc`).
  void cancelActiveOperation() {
    _activeOp?.cancel();
    _activeOp = null;
    if (!_disposed && state.isBusy) {
      state = state.copyWith(isBusy: false);
    }
  }

  String? _currentProjectPath() {
    final path = ref.read(workspaceControllerProvider).activeProjectPath;
    final trimmed = path?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  void _toast(String message, WafaToastTone tone) {
    if (_disposed) return;
    ref.read(toastControllerProvider.notifier).push(message, tone);
  }
}
