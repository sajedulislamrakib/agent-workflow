import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../shell/application/layout_controller.dart';
import '../data/engine_config.dart';
import '../data/mock_agent_repository.dart';
import '../data/sse_agent_repository.dart';
import '../domain/agent_repository.dart';

/// Provides the active [AgentRepository] switched by [EngineConfig.useMockEngine].
final agentRepositoryProvider = Provider<AgentRepository>((ref) {
  if (EngineConfig.useMockEngine) {
    return const MockAgentRepository();
  }
  final endpoint = ref.watch(modelContextProvider.select((c) => c.endpoint));
  final dio = DioClientFactory.create(
    baseUrl: endpoint,
    connectTimeout: ApiEndpoints.connectTimeout,
    receiveTimeout: ApiEndpoints.receiveTimeout,
  );
  ref.onDispose(dio.close);
  return SseAgentRepository(dio: dio);
});

@immutable
class EngineHealthState {
  const EngineHealthState({
    this.isConnected = false,
    this.isChecking = false,
    this.isMockMode = EngineConfig.useMockEngine,
    this.engineName,
    this.lastError,
  });

  final bool isConnected;
  final bool isChecking;
  final bool isMockMode;
  final String? engineName;
  final String? lastError;

  EngineHealthState copyWith({
    bool? isConnected,
    bool? isChecking,
    bool? isMockMode,
    String? engineName,
    String? lastError,
    bool clearError = false,
  }) {
    return EngineHealthState(
      isConnected: isConnected ?? this.isConnected,
      isChecking: isChecking ?? this.isChecking,
      isMockMode: isMockMode ?? this.isMockMode,
      engineName: engineName ?? this.engineName,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}

final engineControllerProvider =
    NotifierProvider<EngineController, EngineHealthState>(EngineController.new);

class EngineController extends Notifier<EngineHealthState> {
  Timer? _pollTimer;
  Timer? _retryTimer;

  @override
  EngineHealthState build() {
    final repo = ref.watch(agentRepositoryProvider);
    ref.onDispose(() {
      _pollTimer?.cancel();
      _retryTimer?.cancel();
    });

    final isMock = EngineConfig.useMockEngine || repo is MockAgentRepository;
    if (!isMock) {
      Future.microtask(() => checkNow(repo));
      _pollTimer = Timer.periodic(
        EngineConfig.healthPollInterval,
        (_) => unawaited(checkNow(repo)),
      );
      return const EngineHealthState(
        isConnected: false,
        isChecking: true,
        isMockMode: false,
      );
    }

    return const EngineHealthState(
      isConnected: true,
      isMockMode: true,
      engineName: 'Mock Engine',
    );
  }

  Future<void> checkNow([AgentRepository? explicitRepo]) async {
    final AgentRepository repo =
        explicitRepo ?? ref.read(agentRepositoryProvider);
    state = state.copyWith(isChecking: true);

    final result = await repo.checkHealth();
    result.fold(
      (failure) {
        state = state.copyWith(
          isConnected: false,
          isChecking: false,
          lastError: failure.message,
        );
        _scheduleAutoRetry();
      },
      (info) {
        _retryTimer?.cancel();
        state = state.copyWith(
          isConnected: info.isOnline,
          isChecking: false,
          engineName: info.engineName,
          clearError: info.isOnline,
          lastError: info.isOnline ? null : 'Local engine reported offline',
        );
      },
    );
  }

  void _scheduleAutoRetry() {
    if (EngineConfig.useMockEngine) return;
    _retryTimer?.cancel();
    _retryTimer = Timer(EngineConfig.autoRetryDelay, () {
      unawaited(checkNow());
    });
  }

  Future<void> retryConnection() async {
    _retryTimer?.cancel();
    await checkNow();
  }
}
