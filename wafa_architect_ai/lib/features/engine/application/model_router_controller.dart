import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/widgets/wafa_toast.dart';
import '../../shell/application/layout_controller.dart';
import '../domain/agent_repository.dart';
import '../data/remote_model_router_repository.dart';
import '../domain/agent_role.dart';
import '../domain/model_router_repository.dart';
import '../domain/provider_grouping.dart';

final modelRouterRepositoryProvider = Provider<ModelRouterRepository>((ref) {
  final endpoint = ref.watch(modelContextProvider.select((c) => c.endpoint));
  final dio = DioClientFactory.create(
    baseUrl: endpoint,
    connectTimeout: ApiEndpoints.connectTimeout,
    receiveTimeout: ApiEndpoints.receiveTimeout,
  );
  ref.onDispose(dio.close);
  return RemoteModelRouterRepository(dio: dio);
});

const String kFavoriteModelsPrefsKey = 'wafa_favorite_models_v1';

@immutable
class ModelRouterState {
  const ModelRouterState({
    this.models = const [],
    this.roles = const [],
    this.activeOverrideId = '',
    this.favoriteModelIds = const {},
    this.isLoading = false,
    this.isLoaded = false,
    this.isBusy = false,
    this.testingModelId,
    this.discoveredOllamaModels = const [],
    this.discoveredProviderModels = const [],
    this.isDiscovering = false,
  });

  final List<RouterModel> models;
  final List<AgentRoleAssignment> roles;

  /// Pinned model id, or `''` for Auto Smart Routing (backend `null`).
  final String activeOverrideId;

  /// Starred model ids (backend flags unioned with locally persisted
  /// favorites so stars survive app restarts).
  final Set<String> favoriteModelIds;

  bool get isAutoRouting => activeOverrideId.isEmpty;
  final bool isLoading;
  final bool isLoaded;
  final bool isBusy;
  final String? testingModelId;
  final List<RouterModel> discoveredOllamaModels;

  /// Models offered by the last custom-provider discovery (unregistered).
  final List<DiscoveredModel> discoveredProviderModels;
  final bool isDiscovering;

  RouterModel? get activeModel {
    for (final model in models) {
      if (model.id == activeOverrideId) return model;
    }
    return null;
  }

  AgentRoleAssignment? assignmentFor(AgentRole role) {
    for (final assignment in roles) {
      if (assignment.role == role) return assignment;
    }
    return null;
  }

  ModelRouterState copyWith({
    List<RouterModel>? models,
    List<AgentRoleAssignment>? roles,
    String? activeOverrideId,
    Set<String>? favoriteModelIds,
    bool? isLoading,
    bool? isLoaded,
    bool? isBusy,
    String? testingModelId,
    bool clearTestingModelId = false,
    List<RouterModel>? discoveredOllamaModels,
    List<DiscoveredModel>? discoveredProviderModels,
    bool? isDiscovering,
  }) {
    return ModelRouterState(
      models: models ?? this.models,
      roles: roles ?? this.roles,
      activeOverrideId: activeOverrideId ?? this.activeOverrideId,
      favoriteModelIds: favoriteModelIds ?? this.favoriteModelIds,
      isLoading: isLoading ?? this.isLoading,
      isLoaded: isLoaded ?? this.isLoaded,
      isBusy: isBusy ?? this.isBusy,
      testingModelId: clearTestingModelId
          ? null
          : (testingModelId ?? this.testingModelId),
      discoveredOllamaModels:
          discoveredOllamaModels ?? this.discoveredOllamaModels,
      discoveredProviderModels:
          discoveredProviderModels ?? this.discoveredProviderModels,
      isDiscovering: isDiscovering ?? this.isDiscovering,
    );
  }
}

final modelRouterControllerProvider =
    NotifierProvider<ModelRouterController, ModelRouterState>(
      ModelRouterController.new,
    );

/// Owns the dynamic model catalog, active model pin, and per-role reasoning
/// assignments. Empty until `GET /api/models` responds; offline stays empty.
class ModelRouterController extends Notifier<ModelRouterState> {
  bool _disposed = false;
  AgentCancellationToken? _activeOp;

  @override
  ModelRouterState build() {
    ref.onDispose(() {
      _disposed = true;
      _activeOp?.cancel();
    });
    final seededId = ref.read(modelContextProvider).modelId;
    unawaited(Future<void>.microtask(load));
    return ModelRouterState(
      activeOverrideId: seededId,
      favoriteModelIds: _loadPersistedFavorites(),
      isLoading: true,
    );
  }

  Set<String> _loadPersistedFavorites() {
    final prefs = ref.read(sharedPreferencesProvider);
    final raw = prefs?.getStringList(kFavoriteModelsPrefsKey);
    if (raw == null) return const {};
    return raw.where((id) => id.isNotEmpty).toSet();
  }

  void _persistFavorites(Set<String> ids) {
    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs != null) {
      unawaited(prefs.setStringList(kFavoriteModelsPrefsKey, ids.toList()));
    }
  }

  /// Toggles a model's star. Persisted locally so favorites survive
  /// restarts even when the backend does not echo `isFavorite` back.
  void toggleFavorite(String modelId) {
    if (modelId.isEmpty || _disposed) return;
    final next = Set<String>.from(state.favoriteModelIds);
    final isFavorite = next.add(modelId);
    if (!isFavorite) next.remove(modelId);
    _persistFavorites(next);
    state = state.copyWith(
      favoriteModelIds: next,
      models: [
        for (final m in state.models)
          if (m.id == modelId) m.copyWith(isFavorite: isFavorite) else m,
      ],
    );
  }

  bool isFavorite(String modelId) =>
      state.favoriteModelIds.contains(modelId) ||
      state.models.any((m) => m.id == modelId && m.isFavorite);

  Future<void> load() async {
    if (_disposed) return;
    state = state.copyWith(isLoading: true);

    final repo = ref.read(modelRouterRepositoryProvider);
    final catalogEither = await repo.fetchCatalog();
    final rolesEither = await repo.fetchAgentRoles();
    if (_disposed) return;

    final catalog = catalogEither.fold(
      (_) => const ModelCatalog(models: []),
      (value) => value,
    );
    final roles = rolesEither.fold(
      (_) => const <AgentRoleAssignment>[],
      (value) => value,
    );
    final favorites = <String>{
      ...state.favoriteModelIds,
      for (final m in catalog.models)
        if (m.isFavorite) m.id,
    };
    final models = [
      for (final m in catalog.models)
        m.isFavorite == favorites.contains(m.id)
            ? m
            : m.copyWith(isFavorite: favorites.contains(m.id)),
    ];
    final activeId = _resolveActiveId(catalog.activeOverrideId, models);

    state = state.copyWith(
      models: models,
      roles: roles,
      activeOverrideId: activeId,
      favoriteModelIds: favorites,
      isLoading: false,
      isLoaded: true,
    );
    _persistFavorites(favorites);
    _syncModelContext(activeId, models);
  }

  /// Pins a model for the primary chat router (`POST /api/models/select`).
  /// `null` (or empty) re-enables Auto Smart Routing.
  Future<void> selectModel(String? modelId) async {
    final normalized = (modelId == null || modelId.isEmpty) ? '' : modelId;
    final previous = state.activeOverrideId;
    state = state.copyWith(activeOverrideId: normalized);
    _syncModelContext(normalized, state.models);

    final token = AgentCancellationToken();
    _activeOp = token;
    final result = await ref
        .read(modelRouterRepositoryProvider)
        .selectModel(
          normalized.isEmpty ? null : normalized,
          cancelToken: token,
        );
    if (_disposed) return;
    result.fold((failure) {
      state = state.copyWith(activeOverrideId: previous);
      _syncModelContext(previous, state.models);
      ref
          .read(toastControllerProvider.notifier)
          .push(failure.message, WafaToastTone.error);
    }, (_) {});
  }

  /// Updates one specialist role's model pin and/or reasoning effort.
  Future<void> updateRole(
    AgentRole role, {
    String? modelId,
    required ReasoningEffort reasoningEffort,
  }) async {
    final previousRoles = state.roles;
    final nextRoles = <AgentRoleAssignment>[
      for (final assignment in state.roles)
        if (assignment.role == role)
          AgentRoleAssignment(
            role: assignment.role,
            title: assignment.title,
            pinnedModelId: modelId,
            reasoningEffort: reasoningEffort,
            effectiveModelId: assignment.effectiveModelId,
            effectiveModelName: assignment.effectiveModelName,
          )
        else
          assignment,
    ];
    state = state.copyWith(roles: nextRoles);

    final token = AgentCancellationToken();
    _activeOp = token;
    final result = await ref
        .read(modelRouterRepositoryProvider)
        .updateAgentRole(
          role: role,
          modelId: modelId,
          reasoningEffort: reasoningEffort,
          cancelToken: token,
        );
    if (_disposed) return;
    result.fold(
      (failure) {
        state = state.copyWith(roles: previousRoles);
        ref
            .read(toastControllerProvider.notifier)
            .push(failure.message, WafaToastTone.error);
      },
      (_) {
        ref
            .read(toastControllerProvider.notifier)
            .push('Updated ${role.label} role', WafaToastTone.success);
      },
    );
  }

  /// Registers a custom provider/model (`POST /api/models/register`).
  Future<RouterModel?> registerModel(ModelRegistrationDraft draft) async {
    final token = AgentCancellationToken();
    _activeOp = token;
    state = state.copyWith(isBusy: true);
    final result = await ref
        .read(modelRouterRepositoryProvider)
        .registerModel(draft, cancelToken: token);
    if (_disposed) return null;
    state = state.copyWith(isBusy: false);
    return result.fold(
      (failure) {
        _toast(failure.message, WafaToastTone.error);
        return null;
      },
      (model) {
        _toast('Registered ${model.displayLabel}', WafaToastTone.success);
        unawaited(load());
        return model;
      },
    );
  }

  /// Tests a registered model live (`POST /api/models/:id/test`).
  Future<void> testModel(String modelId) async {
    final token = AgentCancellationToken();
    _activeOp = token;
    state = state.copyWith(testingModelId: modelId);
    final result = await ref
        .read(modelRouterRepositoryProvider)
        .testModel(modelId, cancelToken: token);
    if (_disposed) return;
    state = state.copyWith(clearTestingModelId: true);
    result.fold((failure) => _toast(failure.message, WafaToastTone.error), (
      test,
    ) {
      final latency = test.latencyMs == null ? '' : ' • ${test.latencyMs}ms';
      _toast(
        test.ok
            ? '$modelId connected$latency'
            : '$modelId connection failed${test.message == null ? '' : ': ${test.message}'}',
        test.ok ? WafaToastTone.success : WafaToastTone.error,
      );
    });
  }

  /// Removes a custom model (`DELETE /api/models/:id`).
  Future<bool> deleteModel(String modelId) async {
    final token = AgentCancellationToken();
    _activeOp = token;
    state = state.copyWith(isBusy: true);
    final result = await ref
        .read(modelRouterRepositoryProvider)
        .deleteModel(modelId, cancelToken: token);
    if (_disposed) return false;
    state = state.copyWith(isBusy: false);
    return result.fold(
      (failure) {
        _toast(failure.message, WafaToastTone.error);
        return false;
      },
      (_) {
        _toast('Removed model $modelId', WafaToastTone.success);
        unawaited(load());
        return true;
      },
    );
  }

  /// Updates one model's tier / reasoning effort and persists it via the
  /// register contract (`POST /api/models/register`, upsert by id).
  /// Credentials are never resent: the stored key stays server-side.
  /// TODO(confirm): backend must treat register as upsert preserving the
  /// stored apiKey when the field is omitted.
  Future<void> updateModelConfiguration(
    String modelId, {
    String? tier,
    ReasoningEffort? reasoningEffort,
  }) async {
    RouterModel? current;
    for (final m in state.models) {
      if (m.id == modelId) current = m;
    }
    if (current == null || _disposed) return;
    final previousModels = state.models;
    final updated = current.copyWith(
      tier: tier ?? current.tier,
      reasoningEffort: reasoningEffort?.apiValue ?? current.reasoningEffort,
    );
    state = state.copyWith(
      models: [
        for (final m in state.models)
          if (m.id == modelId) updated else m,
      ],
    );

    final token = AgentCancellationToken();
    _activeOp = token;
    final result = await ref
        .read(modelRouterRepositoryProvider)
        .registerModel(
          ModelRegistrationDraft(
            id: updated.id,
            label: updated.label,
            provider: updated.provider.isNotEmpty
                ? updated.provider
                : providerTypeFor(updated),
            providerId: updated.providerId,
            providerName: updated.providerName,
            providerType: providerTypeFor(updated),
            modelName: updated.modelName,
            baseURL: updated.baseURL.isEmpty ? null : updated.baseURL,
            tier: updated.tier.isEmpty ? 'coding' : updated.tier,
            reasoningEffort: updated.reasoningEffort,
            isLocalOllama: updated.isLocalOllama,
          ),
          cancelToken: token,
        );
    if (_disposed) return;
    result.fold((failure) {
      state = state.copyWith(models: previousModels);
      _toast(failure.message, WafaToastTone.error);
    }, (_) => _toast('Updated ${updated.displayLabel}', WafaToastTone.success));
  }

  /// Removes every deletable model of one provider (tile "Remove
  /// Provider"). The built-in local Ollama preset is never deleted.
  Future<int> deleteProviderModels(List<String> modelIds) async {
    final targets = modelIds.where((id) => id != kLocalOllamaModelId).toList();
    if (targets.isEmpty) return 0;
    final token = AgentCancellationToken();
    _activeOp = token;
    state = state.copyWith(isBusy: true);
    var removed = 0;
    for (final id in targets) {
      if (_disposed) break;
      final result = await ref
          .read(modelRouterRepositoryProvider)
          .deleteModel(id, cancelToken: token);
      result.fold((_) {}, (_) => removed++);
    }
    if (_disposed) return removed;
    state = state.copyWith(isBusy: false);
    _toast(
      removed > 0
          ? 'Removed provider ($removed model(s))'
          : 'No models removed',
      removed > 0 ? WafaToastTone.success : WafaToastTone.warning,
    );
    if (removed > 0) unawaited(load());
    return removed;
  }

  /// Discovers locally installed Ollama models (`GET /api/models/ollama/local`).
  Future<void> discoverLocalOllamaModels() async {
    final token = AgentCancellationToken();
    _activeOp = token;
    state = state.copyWith(isBusy: true);
    final result = await ref
        .read(modelRouterRepositoryProvider)
        .discoverLocalOllamaModels(cancelToken: token);
    if (_disposed) return;
    state = state.copyWith(isBusy: false);
    result.fold((failure) => _toast(failure.message, WafaToastTone.error), (
      models,
    ) {
      state = state.copyWith(discoveredOllamaModels: models);
      _toast(
        models.isEmpty
            ? 'No local Ollama models found'
            : 'Found ${models.length} local Ollama model(s)',
        models.isEmpty ? WafaToastTone.warning : WafaToastTone.success,
      );
    });
  }

  /// Fetches every model a custom provider offers (`POST /api/models/discover`).
  /// Returns true when discovery completed (even with zero models).
  Future<bool> discoverProviderModels(ProviderDiscoveryDraft draft) async {
    final token = AgentCancellationToken();
    _activeOp = token;
    state = state.copyWith(isDiscovering: true);
    final result = await ref
        .read(modelRouterRepositoryProvider)
        .discoverProviderModels(draft, cancelToken: token);
    if (_disposed) return false;
    return result.fold(
      (failure) {
        state = state.copyWith(isDiscovering: false);
        _toast(failure.message, WafaToastTone.error);
        return false;
      },
      (models) {
        state = state.copyWith(
          isDiscovering: false,
          discoveredProviderModels: models,
        );
        if (models.isEmpty) {
          _toast('Provider offered no models', WafaToastTone.warning);
        }
        return true;
      },
    );
  }

  /// Drops stale discovery results (e.g. after switching provider type).
  void clearProviderDiscovery() {
    if (_disposed) return;
    state = state.copyWith(discoveredProviderModels: const []);
  }

  /// Registers several discovered models in one batch (single catalog
  /// reload afterwards). Returns how many registrations succeeded.
  Future<int> registerModelsBatch(List<ModelRegistrationDraft> drafts) async {
    if (drafts.isEmpty) return 0;
    final repo = ref.read(modelRouterRepositoryProvider);
    state = state.copyWith(isBusy: true);
    var succeeded = 0;
    for (final draft in drafts) {
      if (_disposed) break;
      final token = AgentCancellationToken();
      _activeOp = token;
      final result = await repo.registerModel(draft, cancelToken: token);
      result.fold(
        (failure) => _toast(
          'Failed ${draft.id}: ${failure.message}',
          WafaToastTone.error,
        ),
        (_) => succeeded++,
      );
    }
    if (_disposed) return succeeded;
    state = state.copyWith(isBusy: false);
    if (succeeded > 0) {
      _toast('Registered $succeeded model(s)', WafaToastTone.success);
      await load();
    }
    return succeeded;
  }

  /// Imports a discovered Ollama model into the router registry.
  Future<RouterModel?> importOllamaModel(RouterModel model) {
    return registerModel(
      ModelRegistrationDraft(
        id: model.id,
        label: model.label,
        provider: 'ollama',
        modelName: model.modelName,
        baseURL: 'http://localhost:11434/v1',
        tier: model.tier.isEmpty ? 'coding' : model.tier,
        isLocalOllama: true,
      ),
    );
  }

  /// Resets all specialist roles to auto routing (`DELETE .../roles/all`).
  Future<bool> resetAgentRoles() async {
    final previous = state.roles;
    final token = AgentCancellationToken();
    _activeOp = token;
    state = state.copyWith(isBusy: true);
    final result = await ref
        .read(modelRouterRepositoryProvider)
        .resetAgentRoles(cancelToken: token);
    if (_disposed) return false;
    state = state.copyWith(isBusy: false);
    return result.fold(
      (failure) {
        state = state.copyWith(roles: previous);
        _toast(failure.message, WafaToastTone.error);
        return false;
      },
      (_) {
        _toast('Reset all specialist roles', WafaToastTone.success);
        unawaited(load());
        return true;
      },
    );
  }

  void _toast(String message, WafaToastTone tone) {
    if (_disposed) return;
    ref.read(toastControllerProvider.notifier).push(message, tone);
  }

  String _resolveActiveId(String? candidate, List<RouterModel> models) {
    // A null backend override means Auto Smart Routing — honor it instead
    // of silently pinning the first/local model.
    if (candidate == null) return '';
    if (models.any((m) => m.id == candidate)) return candidate;
    return '';
  }

  void _syncModelContext(String modelId, List<RouterModel> models) {
    final context = ref.read(modelContextProvider);
    if (context.modelId == modelId) return;
    ref
        .read(modelContextProvider.notifier)
        .update(
          context.copyWith(
            modelId: modelId,
            model: modelId.isEmpty
                ? 'Auto Smart Routing'
                : _labelFor(modelId, models),
          ),
        );
  }

  String _labelFor(String modelId, List<RouterModel> models) {
    for (final model in models) {
      if (model.id == modelId) return model.displayLabel;
    }
    return modelId;
  }
}
