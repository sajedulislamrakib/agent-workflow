import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/widgets/wafa_toast.dart';
import '../../engine/domain/agent_repository.dart';
import '../../shell/application/layout_controller.dart';
import '../../workspace/application/workspace_controller.dart';
import '../data/remote_mcp_repository.dart';
import '../domain/mcp_models.dart';
import '../domain/mcp_repository.dart';

/// The trimmed absolute path of the active project (empty when none).
final mcpProjectPathProvider = Provider<String>((ref) {
  final path =
      ref.watch(workspaceControllerProvider.select((s) => s.activeProjectPath));
  return (path ?? '').trim();
});

final mcpRepositoryProvider = Provider<McpRepository>((ref) {
  final endpoint = ref.watch(modelContextProvider.select((c) => c.endpoint));
  final dio = DioClientFactory.create(
    baseUrl: endpoint,
    connectTimeout: ApiEndpoints.connectTimeout,
    receiveTimeout: ApiEndpoints.receiveTimeout,
  );
  ref.onDispose(dio.close);
  return RemoteMcpRepository(dio: dio);
});

final budgetRepositoryProvider = Provider<BudgetRepository>((ref) {
  final endpoint = ref.watch(modelContextProvider.select((c) => c.endpoint));
  final dio = DioClientFactory.create(
    baseUrl: endpoint,
    connectTimeout: ApiEndpoints.connectTimeout,
    receiveTimeout: ApiEndpoints.receiveTimeout,
  );
  ref.onDispose(dio.close);
  return RemoteBudgetRepository(dio: dio);
});

@immutable
class McpState {
  const McpState({
    this.catalog = const McpServerCatalog(),
    this.isLoading = false,
    this.isBusy = false,
    this.hasLoaded = false,
    this.isOffline = false,
    this.testingId,
    this.lastTest,
  });

  final McpServerCatalog catalog;
  final bool isLoading;
  final bool isBusy;
  final bool hasLoaded;
  final bool isOffline;
  final String? testingId;
  final McpTestResult? lastTest;

  List<McpServer> get servers => catalog.servers;

  McpState copyWith({
    McpServerCatalog? catalog,
    bool? isLoading,
    bool? isBusy,
    bool? hasLoaded,
    bool? isOffline,
    String? testingId,
    bool clearTestingId = false,
    McpTestResult? lastTest,
  }) {
    return McpState(
      catalog: catalog ?? this.catalog,
      isLoading: isLoading ?? this.isLoading,
      isBusy: isBusy ?? this.isBusy,
      hasLoaded: hasLoaded ?? this.hasLoaded,
      isOffline: isOffline ?? this.isOffline,
      testingId: clearTestingId ? null : (testingId ?? this.testingId),
      lastTest: lastTest ?? this.lastTest,
    );
  }
}

final mcpControllerProvider =
    NotifierProvider<McpController, McpState>(McpController.new);

/// Owns the dynamic MCP server registry, enabling/disabling servers, testing
/// live connections, and adding/removing custom servers.
class McpController extends Notifier<McpState> {
  AgentCancellationToken? _activeOp;
  bool _disposed = false;

  @override
  McpState build() {
    ref.onDispose(() {
      _disposed = true;
      _activeOp?.cancel();
    });
    unawaited(Future<void>.microtask(load));
    return const McpState(isLoading: true);
  }

  Future<void> load() async {
    if (_disposed) return;
    state = state.copyWith(isLoading: true);
    final result = await ref
        .read(mcpRepositoryProvider)
        .fetchServers(projectPath: ref.read(mcpProjectPathProvider));
    if (_disposed) return;
    result.fold(
      (_) => state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        isOffline: true,
        catalog: const McpServerCatalog(),
      ),
      (catalog) => state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        isOffline: false,
        catalog: catalog,
      ),
    );
  }

  /// Enables/disables a server or changes its activation mode (`PATCH`).
  Future<bool> setEnabled(
    McpServer server, {
    bool? enabled,
    McpActivationMode? activationMode,
  }) async {
    final nextEnabled = enabled ?? server.enabled;
    final nextMode = activationMode ?? server.activationMode;
    _optimistic(server.id, enabled: nextEnabled, activationMode: nextMode);

    final token = AgentCancellationToken();
    _activeOp = token;
    state = state.copyWith(isBusy: true);
    final result = await ref.read(mcpRepositoryProvider).setServerEnabled(
          server.id,
          enabled: nextEnabled,
          activationMode: nextMode,
          cancelToken: token,
        );
    if (_disposed) return false;
    state = state.copyWith(isBusy: false);
    return result.fold(
      (failure) {
        _toast(failure.message, WafaToastTone.error);
        unawaited(load());
        return false;
      },
      (_) {
        _toast(
          '${server.label} ${nextEnabled ? 'enabled' : 'disabled'}',
          WafaToastTone.success,
        );
        return true;
      },
    );
  }

  /// Live-tests a server connection (`POST /api/mcp/servers/:id/test`).
  Future<void> testConnection(McpServer server) async {
    state = state.copyWith(testingId: server.id);
    final result =
        await ref.read(mcpRepositoryProvider).testServer(server.id);
    if (_disposed) return;
    state = state.copyWith(clearTestingId: true);
    result.fold(
      (failure) => _toast(failure.message, WafaToastTone.error),
      (test) {
        state = state.copyWith(lastTest: test);
        _toast(
          test.ok
              ? '${server.label} OK • ${test.toolsCount} tools'
              : '${server.label} unreachable',
          test.ok ? WafaToastTone.success : WafaToastTone.error,
        );
      },
    );
  }

  /// Adds or updates a custom MCP server (`POST /api/mcp/servers`).
  Future<bool> addServer(McpServerDraft draft) async {
    final token = AgentCancellationToken();
    _activeOp = token;
    state = state.copyWith(isBusy: true);
    final result = await ref
        .read(mcpRepositoryProvider)
        .upsertServer(draft, cancelToken: token);
    if (_disposed) return false;
    state = state.copyWith(isBusy: false);
    return result.fold(
      (failure) {
        _toast(failure.message, WafaToastTone.error);
        return false;
      },
      (_) {
        _toast('Saved MCP server ${draft.label}', WafaToastTone.success);
        unawaited(load());
        return true;
      },
    );
  }

  /// Removes a custom MCP server (`DELETE /api/mcp/servers/:id`).
  Future<bool> removeServer(McpServer server) async {
    final token = AgentCancellationToken();
    _activeOp = token;
    state = state.copyWith(isBusy: true);
    final result = await ref
        .read(mcpRepositoryProvider)
        .removeServer(server.id, cancelToken: token);
    if (_disposed) return false;
    state = state.copyWith(isBusy: false);
    return result.fold(
      (failure) {
        _toast(failure.message, WafaToastTone.error);
        return false;
      },
      (_) {
        _toast('Removed ${server.label}', WafaToastTone.success);
        unawaited(load());
        return true;
      },
    );
  }

  void cancelActiveOperation() {
    _activeOp?.cancel();
    _activeOp = null;
    if (!_disposed && state.isBusy) state = state.copyWith(isBusy: false);
  }

  void _optimistic(
    String id, {
    required bool enabled,
    required McpActivationMode activationMode,
  }) {
    state = state.copyWith(
      catalog: McpServerCatalog(
        servers: [
          for (final s in state.servers)
            if (s.id == id)
              s.copyWith(enabled: enabled, activationMode: activationMode)
            else
              s,
        ],
        presets: state.catalog.presets,
        detectedProjectStacks: state.catalog.detectedProjectStacks,
      ),
    );
  }

  void _toast(String message, WafaToastTone tone) {
    if (_disposed) return;
    ref.read(toastControllerProvider.notifier).push(message, tone);
  }
}
