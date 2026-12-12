import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import '../../../core/widgets/wafa_toast.dart';
import '../../engine/domain/agent_repository.dart';
import '../../shell/application/layout_controller.dart';
import '../../workspace/application/workspace_controller.dart';
import '../domain/settings_tools_models.dart';
import '../domain/settings_tools_repository.dart';
import 'settings_tools_providers.dart';

@immutable
class FlutterToolsState {
  const FlutterToolsState({
    this.status = const FlutterToolStatus(),
    this.projectPath,
    this.isLoading = false,
    this.isBusy = false,
    this.hasLoaded = false,
    this.isOffline = false,
    this.lastMessage,
  });

  final FlutterToolStatus status;
  final String? projectPath;
  final bool isLoading;
  final bool isBusy;
  final bool hasLoaded;
  final bool isOffline;
  final String? lastMessage;

  FlutterToolsState copyWith({
    FlutterToolStatus? status,
    String? projectPath,
    bool? isLoading,
    bool? isBusy,
    bool? hasLoaded,
    bool? isOffline,
    String? lastMessage,
  }) {
    return FlutterToolsState(
      status: status ?? this.status,
      projectPath: projectPath ?? this.projectPath,
      isLoading: isLoading ?? this.isLoading,
      isBusy: isBusy ?? this.isBusy,
      hasLoaded: hasLoaded ?? this.hasLoaded,
      isOffline: isOffline ?? this.isOffline,
      lastMessage: lastMessage ?? this.lastMessage,
    );
  }
}

final flutterToolsControllerProvider =
    NotifierProvider<FlutterToolsController, FlutterToolsState>(
  FlutterToolsController.new,
);

/// Owns Flutter DevTools/DTD status and the live tool actions surfaced in
/// the Flutter DevTools & Release settings pane.
class FlutterToolsController extends Notifier<FlutterToolsState> {
  AgentCancellationToken? _activeOp;
  bool _disposed = false;

  @override
  FlutterToolsState build() {
    ref.onDispose(() {
      _disposed = true;
      _activeOp?.cancel();
    });
    ref.listen<String>(
      workspaceControllerProvider.select(
        (s) => '${s.activeProjectPath ?? ''}|${s.activeWorkspaceId}',
      ),
      (_, _) {
        Future<void>.microtask(() {
          if (!_disposed) unawaited(load());
        });
      },
      fireImmediately: true,
    );
    return const FlutterToolsState(isLoading: true);
  }

  Future<void> load() async {
    if (_disposed) return;
    final root = settingsProjectRoot(ref);
    state = state.copyWith(isLoading: true, projectPath: root.isEmpty ? null : root);
    final result = await ref
        .read(settingsToolsRepositoryProvider)
        .fetchFlutterStatus(root: root.isEmpty ? null : root);
    if (_disposed) return;
    result.fold(
      (_) => state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        isOffline: true,
        status: const FlutterToolStatus(),
      ),
      (status) => state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        isOffline: false,
        status: status,
      ),
    );
  }

  Future<bool> connectDtd(String dtdUri) {
    return _run(
      successMessage: 'Connected to Flutter DevTools',
      action: (repo, root, token) => repo.connectFlutterDtd(
        projectPath: root,
        dtdUri: dtdUri.trim(),
        cancelToken: token,
      ),
      afterSuccess: load,
    );
  }

  Future<bool> hotReload({bool fullRestart = false}) {
    return _run(
      successMessage: fullRestart ? 'Hot restart complete' : 'Hot reload complete',
      action: (repo, root, token) => repo.hotReloadFlutter(
        projectPath: root,
        fullRestart: fullRestart,
        cancelToken: token,
      ),
    );
  }

  Future<bool> audit(String mode) {
    return _run(
      successMessage: 'Audit ($mode) complete',
      action: (repo, root, token) => repo.auditFlutter(
        projectPath: root,
        mode: mode,
        cancelToken: token,
      ),
    );
  }

  Future<bool> configurePermissions(List<String> permissions) {
    return _run(
      successMessage: 'Permissions configured',
      action: (repo, root, token) => repo.configurePermissions(
        projectPath: root,
        permissions: permissions,
        cancelToken: token,
      ),
    );
  }

  Future<bool> runGoldenQa({bool updateGoldens = false}) {
    return _run(
      successMessage:
          updateGoldens ? 'Golden files updated' : 'Golden visual QA complete',
      action: (repo, root, token) => repo.runGoldenQa(
        projectPath: root,
        updateGoldens: updateGoldens,
        cancelToken: token,
      ),
    );
  }

  Future<bool> prepareRelease({
    required String bumpType,
    String? appName,
  }) {
    return _run(
      successMessage: 'Release prepared ($bumpType)',
      action: (repo, root, token) => repo.prepareRelease(
        projectPath: root,
        bumpType: bumpType,
        appName: appName,
        cancelToken: token,
      ),
    );
  }

  Future<bool> _run({
    required String successMessage,
    required Future<Either<Failure, SettingsActionResult>> Function(
      SettingsToolsRepository repo,
      String root,
      AgentCancellationToken token,
    ) action,
    Future<void> Function()? afterSuccess,
  }) async {
    final root = settingsProjectRoot(ref);
    if (root.isEmpty) {
      _toast('Open a Flutter project first', WafaToastTone.error);
      return false;
    }
    final token = AgentCancellationToken();
    _activeOp = token;
    state = state.copyWith(isBusy: true);
    final result = await action(
      ref.read(settingsToolsRepositoryProvider),
      root,
      token,
    );
    if (_disposed) return false;
    state = state.copyWith(isBusy: false);
    return result.fold(
      (failure) {
        state = state.copyWith(lastMessage: failure.message);
        _toast(failure.message, WafaToastTone.error);
        return false;
      },
      (actionResult) {
        final message = actionResult.message ?? successMessage;
        state = state.copyWith(lastMessage: message);
        _toast(
          message,
          actionResult.ok ? WafaToastTone.success : WafaToastTone.error,
        );
        if (actionResult.ok && afterSuccess != null) {
          unawaited(afterSuccess());
        }
        return actionResult.ok;
      },
    );
  }

  void cancelActiveOperation() {
    _activeOp?.cancel();
    _activeOp = null;
    if (!_disposed && state.isBusy) state = state.copyWith(isBusy: false);
  }

  void _toast(String message, WafaToastTone tone) {
    if (_disposed) return;
    ref.read(toastControllerProvider.notifier).push(message, tone);
  }
}
