import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/wafa_toast.dart';
import '../../engine/domain/agent_repository.dart';
import '../../shell/application/layout_controller.dart';
import '../domain/settings_tools_models.dart';
import 'settings_tools_providers.dart';

@immutable
class TelemetryState {
  const TelemetryState({
    this.usage = const UsageAnalytics(),
    this.isLoading = false,
    this.isBusy = false,
    this.hasLoaded = false,
    this.isOffline = false,
  });

  final UsageAnalytics usage;
  final bool isLoading;
  final bool isBusy;
  final bool hasLoaded;
  final bool isOffline;

  TelemetryState copyWith({
    UsageAnalytics? usage,
    bool? isLoading,
    bool? isBusy,
    bool? hasLoaded,
    bool? isOffline,
  }) {
    return TelemetryState(
      usage: usage ?? this.usage,
      isLoading: isLoading ?? this.isLoading,
      isBusy: isBusy ?? this.isBusy,
      hasLoaded: hasLoaded ?? this.hasLoaded,
      isOffline: isOffline ?? this.isOffline,
    );
  }
}

final telemetryControllerProvider =
    NotifierProvider<TelemetryController, TelemetryState>(
  TelemetryController.new,
);

/// Owns token & cost telemetry (`GET`/`DELETE /api/analytics/usage`).
class TelemetryController extends Notifier<TelemetryState> {
  AgentCancellationToken? _activeOp;
  bool _disposed = false;

  @override
  TelemetryState build() {
    ref.onDispose(() {
      _disposed = true;
      _activeOp?.cancel();
    });
    unawaited(Future<void>.microtask(load));
    return const TelemetryState(isLoading: true);
  }

  Future<void> load() async {
    if (_disposed) return;
    state = state.copyWith(isLoading: true);
    final root = settingsProjectRoot(ref);
    final result = await ref.read(settingsToolsRepositoryProvider).fetchUsage(
          projectPath: root.isEmpty ? null : root,
        );
    if (_disposed) return;
    result.fold(
      (_) => state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        isOffline: true,
        usage: const UsageAnalytics(),
      ),
      (usage) => state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        isOffline: false,
        usage: usage,
      ),
    );
  }

  Future<bool> reset() async {
    final token = AgentCancellationToken();
    _activeOp = token;
    state = state.copyWith(isBusy: true);
    final result = await ref
        .read(settingsToolsRepositoryProvider)
        .resetUsage(cancelToken: token);
    if (_disposed) return false;
    state = state.copyWith(isBusy: false);
    return result.fold(
      (failure) {
        _toast(failure.message, WafaToastTone.error);
        return false;
      },
      (_) {
        state = state.copyWith(usage: const UsageAnalytics());
        _toast('Telemetry counters reset', WafaToastTone.success);
        return true;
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
