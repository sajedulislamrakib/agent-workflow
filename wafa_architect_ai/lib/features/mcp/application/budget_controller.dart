import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/wafa_toast.dart';
import '../../engine/domain/agent_repository.dart';
import '../../shell/application/layout_controller.dart';
import '../domain/mcp_models.dart';
import 'mcp_controller.dart';

@immutable
class BudgetState {
  const BudgetState({
    this.config = const BudgetConfig(),
    this.isLoading = false,
    this.isBusy = false,
    this.hasLoaded = false,
    this.isOffline = false,
  });

  final BudgetConfig config;
  final bool isLoading;
  final bool isBusy;
  final bool hasLoaded;
  final bool isOffline;

  BudgetState copyWith({
    BudgetConfig? config,
    bool? isLoading,
    bool? isBusy,
    bool? hasLoaded,
    bool? isOffline,
  }) {
    return BudgetState(
      config: config ?? this.config,
      isLoading: isLoading ?? this.isLoading,
      isBusy: isBusy ?? this.isBusy,
      hasLoaded: hasLoaded ?? this.hasLoaded,
      isOffline: isOffline ?? this.isOffline,
    );
  }
}

final budgetControllerProvider =
    NotifierProvider<BudgetController, BudgetState>(BudgetController.new);

/// Owns the 24/7 low-cost budget guard config & fallback chain
/// (`GET`/`PUT /api/budget`).
class BudgetController extends Notifier<BudgetState> {
  AgentCancellationToken? _activeOp;
  bool _disposed = false;

  @override
  BudgetState build() {
    ref.onDispose(() {
      _disposed = true;
      _activeOp?.cancel();
    });
    unawaited(Future<void>.microtask(load));
    return const BudgetState(isLoading: true);
  }

  Future<void> load() async {
    if (_disposed) return;
    state = state.copyWith(isLoading: true);
    final result = await ref.read(budgetRepositoryProvider).fetchBudget();
    if (_disposed) return;
    result.fold(
      (_) => state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        isOffline: true,
        config: const BudgetConfig(),
      ),
      (config) => state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        isOffline: false,
        config: config,
      ),
    );
  }

  /// Persists the current (or provided) config (`PUT /api/budget`).
  Future<bool> save(BudgetConfig config) async {
    final previous = state.config;
    state = state.copyWith(config: config, isBusy: true);
    final token = AgentCancellationToken();
    _activeOp = token;
    final result =
        await ref.read(budgetRepositoryProvider).saveBudget(config, cancelToken: token);
    if (_disposed) return false;
    state = state.copyWith(isBusy: false);
    return result.fold(
      (failure) {
        state = state.copyWith(config: previous);
        _toast(failure.message, WafaToastTone.error);
        return false;
      },
      (_) {
        _toast('Budget guard saved', WafaToastTone.success);
        return true;
      },
    );
  }

  /// Moves a fallback model up/down the ordered chain and persists.
  Future<bool> moveFallback(int index, int delta) async {
    final order = [...state.config.fallbackOrder];
    final target = index + delta;
    if (target < 0 || target >= order.length) return false;
    final item = order.removeAt(index);
    order.insert(target, item);
    return save(state.config.copyWith(fallbackOrder: order));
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
