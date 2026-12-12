import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/widgets/wafa_toast.dart';
import '../../engine/domain/agent_repository.dart';
import '../../shell/application/layout_controller.dart';
import '../../workspace/application/workspace_controller.dart';
import '../data/remote_orchestrator_repository.dart';
import '../domain/orchestrator_models.dart';
import '../domain/orchestrator_repository.dart';

/// The trimmed absolute path of the active project (empty when none).
final orchestratorProjectPathProvider = Provider<String>((ref) {
  final path =
      ref.watch(workspaceControllerProvider.select((s) => s.activeProjectPath));
  return (path ?? '').trim();
});

final orchestratorRepositoryProvider = Provider<OrchestratorRepository>((ref) {
  final endpoint = ref.watch(modelContextProvider.select((c) => c.endpoint));
  final dio = DioClientFactory.create(
    baseUrl: endpoint,
    connectTimeout: ApiEndpoints.connectTimeout,
    receiveTimeout: ApiEndpoints.receiveTimeout,
  );
  ref.onDispose(dio.close);
  return RemoteOrchestratorRepository(dio: dio);
});

final approvalRepositoryProvider = Provider<ApprovalRepository>((ref) {
  final endpoint = ref.watch(modelContextProvider.select((c) => c.endpoint));
  final dio = DioClientFactory.create(
    baseUrl: endpoint,
    connectTimeout: ApiEndpoints.connectTimeout,
    receiveTimeout: ApiEndpoints.receiveTimeout,
  );
  ref.onDispose(dio.close);
  return RemoteApprovalRepository(dio: dio);
});

@immutable
class OrchestratorState {
  const OrchestratorState({
    this.plans = const [],
    this.activePlanId,
    this.isLoading = false,
    this.isBusy = false,
    this.hasLoaded = false,
    this.isOffline = false,
  });

  final List<ExecutionPlan> plans;
  final String? activePlanId;
  final bool isLoading;
  final bool isBusy;
  final bool hasLoaded;
  final bool isOffline;

  ExecutionPlan? get activePlan {
    if (plans.isEmpty) return null;
    final id = activePlanId;
    if (id == null) return plans.first;
    return plans.where((p) => p.planId == id).firstOrNull ?? plans.first;
  }

  int get awaitingApprovalCount =>
      plans.where((p) => p.status.isAwaitingApproval).length;

  OrchestratorState copyWith({
    List<ExecutionPlan>? plans,
    String? activePlanId,
    bool? isLoading,
    bool? isBusy,
    bool? hasLoaded,
    bool? isOffline,
  }) {
    return OrchestratorState(
      plans: plans ?? this.plans,
      activePlanId: activePlanId ?? this.activePlanId,
      isLoading: isLoading ?? this.isLoading,
      isBusy: isBusy ?? this.isBusy,
      hasLoaded: hasLoaded ?? this.hasLoaded,
      isOffline: isOffline ?? this.isOffline,
    );
  }
}

final orchestratorControllerProvider =
    NotifierProvider<OrchestratorController, OrchestratorState>(
  OrchestratorController.new,
);

/// Owns autonomous execution plans: generate (auto-plan), list, select and
/// approve/reject, binding an [AgentCancellationToken] to each request.
class OrchestratorController extends Notifier<OrchestratorState> {
  AgentCancellationToken? _activeOp;
  bool _disposed = false;

  @override
  OrchestratorState build() {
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
            state = const OrchestratorState();
          } else {
            unawaited(load());
          }
        });
      },
      fireImmediately: true,
    );
    return const OrchestratorState();
  }

  /// Lists plans for the active project (`GET /api/orchestrator/plans`).
  Future<void> load() async {
    if (_disposed) return;
    state = state.copyWith(isLoading: true);
    final result = await ref
        .read(orchestratorRepositoryProvider)
        .listPlans(projectPath: ref.read(orchestratorProjectPathProvider));
    if (_disposed) return;
    result.fold(
      (_) => state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        isOffline: true,
        plans: const [],
      ),
      (plans) => state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        isOffline: false,
        plans: plans,
      ),
    );
  }

  /// Generates a new execution plan (`POST /api/orchestrator/plan`).
  Future<ExecutionPlan?> generatePlan(String goal) async {
    final trimmedGoal = goal.trim();
    if (trimmedGoal.isEmpty) {
      _toast('Enter a goal to auto-plan', WafaToastTone.error);
      return null;
    }
    final path = ref.read(orchestratorProjectPathProvider);
    if (path.isEmpty) {
      _toast('Open a project before auto-planning', WafaToastTone.error);
      return null;
    }
    final token = AgentCancellationToken();
    _activeOp = token;
    state = state.copyWith(isBusy: true);
    final result = await ref.read(orchestratorRepositoryProvider).generatePlan(
          projectPath: path,
          goal: trimmedGoal,
          cancelToken: token,
        );
    if (_disposed) return null;
    state = state.copyWith(isBusy: false);
    return result.fold(
      (failure) {
        _toast(failure.message, WafaToastTone.error);
        return null;
      },
      (plan) {
        state = state.copyWith(
          plans: [plan, ...state.plans.where((p) => p.planId != plan.planId)],
          activePlanId: plan.planId,
          hasLoaded: true,
        );
        _toast('Execution plan ready — review & approve', WafaToastTone.success);
        return plan;
      },
    );
  }

  /// Approves or rejects a plan (`POST /api/orchestrator/plans/:id/approve`).
  Future<bool> approvePlan(ExecutionPlan plan, {required bool approved}) async {
    final token = AgentCancellationToken();
    _activeOp = token;
    state = state.copyWith(isBusy: true);
    final result = await ref
        .read(orchestratorRepositoryProvider)
        .approvePlan(plan.planId, approved: approved, cancelToken: token);
    if (_disposed) return false;
    state = state.copyWith(isBusy: false);
    return result.fold(
      (failure) {
        _toast(failure.message, WafaToastTone.error);
        return false;
      },
      (updated) {
        state = state.copyWith(
          plans: [
            for (final p in state.plans)
              if (p.planId == updated.planId) updated else p,
          ],
          activePlanId: updated.planId,
        );
        _toast(
          approved ? 'Plan approved — running waves' : 'Plan rejected',
          approved ? WafaToastTone.success : WafaToastTone.warning,
        );
        return true;
      },
    );
  }

  void selectPlan(String planId) {
    state = state.copyWith(activePlanId: planId);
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

@immutable
class ApprovalState {
  const ApprovalState({
    this.pending = const [],
    this.isLoading = false,
    this.isBusy = false,
    this.hasLoaded = false,
    this.isOffline = false,
  });

  final List<ApprovalItem> pending;
  final bool isLoading;
  final bool isBusy;
  final bool hasLoaded;
  final bool isOffline;

  ApprovalState copyWith({
    List<ApprovalItem>? pending,
    bool? isLoading,
    bool? isBusy,
    bool? hasLoaded,
    bool? isOffline,
  }) {
    return ApprovalState(
      pending: pending ?? this.pending,
      isLoading: isLoading ?? this.isLoading,
      isBusy: isBusy ?? this.isBusy,
      hasLoaded: hasLoaded ?? this.hasLoaded,
      isOffline: isOffline ?? this.isOffline,
    );
  }
}

final approvalsControllerProvider =
    NotifierProvider<ApprovalsController, ApprovalState>(
  ApprovalsController.new,
);

/// Owns the pending human-in-the-loop approval gates (`/api/approvals/*`).
class ApprovalsController extends Notifier<ApprovalState> {
  AgentCancellationToken? _activeOp;
  bool _disposed = false;

  @override
  ApprovalState build() {
    ref.onDispose(() {
      _disposed = true;
      _activeOp?.cancel();
    });
    unawaited(Future<void>.microtask(load));
    return const ApprovalState(isLoading: true);
  }

  Future<void> load() async {
    if (_disposed) return;
    state = state.copyWith(isLoading: true);
    final result = await ref.read(approvalRepositoryProvider).listPending();
    if (_disposed) return;
    result.fold(
      (_) => state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        isOffline: true,
        pending: const [],
      ),
      (items) => state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        isOffline: false,
        pending: items,
      ),
    );
  }

  /// Resolves an approval gate (`POST /api/approvals/:id/resolve`).
  Future<bool> resolve(ApprovalItem item, {required bool approved}) async {
    final previous = state.pending;
    state = state.copyWith(
      pending: [for (final a in previous) if (a.id != item.id) a],
      isBusy: true,
    );
    final token = AgentCancellationToken();
    _activeOp = token;
    final result = await ref
        .read(approvalRepositoryProvider)
        .resolve(item.id, approved: approved, cancelToken: token);
    if (_disposed) return false;
    state = state.copyWith(isBusy: false);
    return result.fold(
      (failure) {
        state = state.copyWith(pending: previous);
        _toast(failure.message, WafaToastTone.error);
        return false;
      },
      (_) {
        _toast(
          approved
              ? 'Approved ${item.actionLabel.toLowerCase()} ${item.target}'
              : 'Rejected ${item.actionLabel.toLowerCase()} ${item.target}',
          approved ? WafaToastTone.success : WafaToastTone.warning,
        );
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
