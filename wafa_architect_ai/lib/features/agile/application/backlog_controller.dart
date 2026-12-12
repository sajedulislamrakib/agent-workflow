import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/widgets/wafa_toast.dart';
import '../../engine/domain/agent_repository.dart';
import '../../shell/application/layout_controller.dart';
import '../../workspace/application/workspace_controller.dart';
import '../data/remote_agile_repository.dart';
import '../domain/agile_models.dart';
import '../domain/agile_repository.dart';

/// The trimmed absolute path of the active project (empty when none).
final backlogProjectPathProvider = Provider<String>((ref) {
  final path =
      ref.watch(workspaceControllerProvider.select((s) => s.activeProjectPath));
  return (path ?? '').trim();
});

final agileRepositoryProvider = Provider<AgileRepository>((ref) {
  final endpoint = ref.watch(modelContextProvider.select((c) => c.endpoint));
  final dio = DioClientFactory.create(
    baseUrl: endpoint,
    connectTimeout: ApiEndpoints.connectTimeout,
    receiveTimeout: ApiEndpoints.receiveTimeout,
  );
  ref.onDispose(dio.close);
  return RemoteAgileRepository(dio: dio);
});

@immutable
class BacklogState {
  const BacklogState({
    this.items = const [],
    this.projectPath,
    this.isLoading = false,
    this.isBusy = false,
    this.isPaused = false,
    this.hasLoaded = false,
  });

  final List<BacklogItem> items;
  final String? projectPath;
  final bool isLoading;
  final bool isBusy;
  final bool isPaused;
  final bool hasLoaded;

  int get activeCount =>
      items.where((i) => i.status.isActive).length;
  int get queuedCount => items.where((i) => i.status.isQueued).length;
  int get completedCount =>
      items.where((i) => i.status == BacklogStatus.completed).length;
  int get failedCount => items.where((i) => i.status == BacklogStatus.failed).length;

  bool get hasQueue => activeCount + queuedCount > 0;

  List<BacklogItem> get inProgressItems =>
      items.where((i) => i.status.isActive).toList(growable: false);
  List<BacklogItem> get queuedItems =>
      items.where((i) => i.status.isQueued).toList(growable: false);
  List<BacklogItem> get completedItems =>
      items.where((i) => i.status.isTerminal).toList(growable: false);

  BacklogState copyWith({
    List<BacklogItem>? items,
    String? projectPath,
    bool clearProjectPath = false,
    bool? isLoading,
    bool? isBusy,
    bool? isPaused,
    bool? hasLoaded,
  }) {
    return BacklogState(
      items: items ?? this.items,
      projectPath: clearProjectPath ? null : (projectPath ?? this.projectPath),
      isLoading: isLoading ?? this.isLoading,
      isBusy: isBusy ?? this.isBusy,
      isPaused: isPaused ?? this.isPaused,
      hasLoaded: hasLoaded ?? this.hasLoaded,
    );
  }
}

final backlogControllerProvider =
    NotifierProvider<BacklogController, BacklogState>(BacklogController.new);

/// Owns the sequential sprint queue for the active project and every
/// enqueue / reorder / delete / pause-resume flow, binding an
/// [AgentCancellationToken] to the mutating operations.
class BacklogController extends Notifier<BacklogState> {
  AgentCancellationToken? _activeOp;
  bool _disposed = false;

  @override
  BacklogState build() {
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
            state = const BacklogState();
          } else {
            unawaited(load(path));
          }
        });
      },
      fireImmediately: true,
    );

    return const BacklogState();
  }

  /// Fetches the backlog queue for [projectPath] (`GET /api/agile/backlog`).
  Future<void> load(String projectPath) async {
    if (_disposed) return;
    state = state.copyWith(isLoading: true, projectPath: projectPath);
    final result = await ref
        .read(agileRepositoryProvider)
        .listBacklog(projectPath: projectPath);
    if (_disposed) return;
    result.fold(
      (_) => state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        items: const [],
      ),
      (items) => state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        projectPath: projectPath,
        items: items,
      ),
    );
  }

  /// Re-fetches the queue for the currently anchored project.
  Future<void> refresh() async {
    final path = state.projectPath ?? _currentProjectPath();
    if (path == null || path.isEmpty) return;
    await load(path);
  }

  /// Enqueues a feature/story (`POST /api/agile/backlog`).
  ///
  /// Returns the created item on success so callers (e.g. Blueprint approval)
  /// can link it, or null when the request failed.
  Future<BacklogItem?> enqueue({
    required String title,
    required String requirements,
    BacklogPriority priority = BacklogPriority.medium,
    BacklogExecutionMode executionMode = BacklogExecutionMode.sdlc,
    String? modelId,
  }) async {
    final path = _currentProjectPath() ?? state.projectPath ?? '';
    final token = AgentCancellationToken();
    _activeOp = token;
    state = state.copyWith(isBusy: true);

    final result = await ref.read(agileRepositoryProvider).enqueue(
          projectPath: path,
          title: title,
          requirements: requirements,
          priority: priority,
          executionMode: executionMode,
          modelId: modelId,
          cancelToken: token,
        );
    if (_disposed) return null;
    state = state.copyWith(isBusy: false);
    return result.fold(
      (failure) {
        _toast(failure.message, WafaToastTone.error);
        return null;
      },
      (enqueued) {
        _toast(
          'Queued “${enqueued.item.title}” • position ${enqueued.queuePosition}',
          WafaToastTone.success,
        );
        if (path.isNotEmpty) unawaited(load(path));
        return enqueued.item;
      },
    );
  }

  /// Removes a queued item (`DELETE /api/agile/backlog/:id`).
  Future<bool> removeItem(String id) async {
    final token = AgentCancellationToken();
    _activeOp = token;
    state = state.copyWith(isBusy: true);
    final result =
        await ref.read(agileRepositoryProvider).removeItem(id, cancelToken: token);
    if (_disposed) return false;
    state = state.copyWith(isBusy: false);
    return result.fold(
      (failure) {
        _toast(failure.message, WafaToastTone.error);
        return false;
      },
      (_) {
        _toast('Removed queued feature', WafaToastTone.success);
        unawaited(refresh());
        return true;
      },
    );
  }

  /// Reorders / re-prioritizes a queued item (`PATCH /api/agile/backlog/:id`).
  Future<bool> updatePriority(String id, BacklogPriority priority) async {
    final token = AgentCancellationToken();
    _activeOp = token;
    state = state.copyWith(isBusy: true);
    final result = await ref.read(agileRepositoryProvider).updateItem(
          id: id,
          priority: priority,
          cancelToken: token,
        );
    if (_disposed) return false;
    state = state.copyWith(isBusy: false);
    return result.fold(
      (failure) {
        _toast(failure.message, WafaToastTone.error);
        return false;
      },
      (_) {
        unawaited(refresh());
        return true;
      },
    );
  }

  /// Pauses / resumes the project queue worker (`POST /api/agile/backlog/control`).
  Future<bool> setPaused(bool paused) async {
    final path = _currentProjectPath() ?? state.projectPath;
    if (path == null || path.isEmpty) {
      _toast('Open a project to control the queue', WafaToastTone.error);
      return false;
    }
    final token = AgentCancellationToken();
    _activeOp = token;
    state = state.copyWith(isBusy: true);
    final result = await ref.read(agileRepositoryProvider).controlQueue(
          projectPath: path,
          paused: paused,
          cancelToken: token,
        );
    if (_disposed) return false;
    state = state.copyWith(isBusy: false);
    return result.fold(
      (failure) {
        _toast(failure.message, WafaToastTone.error);
        return false;
      },
      (_) {
        state = state.copyWith(isPaused: paused);
        _toast(
          paused ? 'Sprint queue paused' : 'Sprint queue resumed',
          WafaToastTone.success,
        );
        return true;
      },
    );
  }

  /// Cancels any in-flight backlog operation (e.g. on `Esc`).
  void cancelActiveOperation() {
    _activeOp?.cancel();
    _activeOp = null;
    if (!_disposed && state.isBusy) {
      state = state.copyWith(isBusy: false);
    }
  }

  String? _currentProjectPath() {
    final path =
        ref.read(workspaceControllerProvider).activeProjectPath?.trim() ?? '';
    return path.isEmpty ? null : path;
  }

  void _toast(String message, WafaToastTone tone) {
    if (_disposed) return;
    ref.read(toastControllerProvider.notifier).push(message, tone);
  }
}
