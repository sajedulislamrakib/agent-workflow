import 'package:flutter/foundation.dart';

/// Execution phase grouping for the 11 specialist agent roles.
enum AgentPhase { discovery, design, implementation, verification, delivery }

extension AgentPhaseX on AgentPhase {
  String get label => switch (this) {
    AgentPhase.discovery => 'Discovery',
    AgentPhase.design => 'Design',
    AgentPhase.implementation => 'Implementation',
    AgentPhase.verification => 'Verification & Self-Healing',
    AgentPhase.delivery => 'Delivery',
  };
}

/// Reasoning effort tier applied per specialist role.
enum ReasoningEffort { auto, low, medium, high }

extension ReasoningEffortX on ReasoningEffort {
  String get apiValue => name;

  String get label => switch (this) {
    ReasoningEffort.auto => 'Auto',
    ReasoningEffort.low => 'Low',
    ReasoningEffort.medium => 'Med',
    ReasoningEffort.high => 'High',
  };
}

ReasoningEffort reasoningEffortFromString(String? raw) {
  switch ((raw ?? '').toLowerCase()) {
    case 'low':
      return ReasoningEffort.low;
    case 'medium':
    case 'med':
      return ReasoningEffort.medium;
    case 'high':
      return ReasoningEffort.high;
    default:
      return ReasoningEffort.auto;
  }
}

/// The 11 specialist agent lanes supported by the local engine.
enum AgentRole {
  orchestrator,
  supervisor,
  requirements,
  architect,
  researcher,
  backend,
  frontend,
  qa,
  debugger,
  docs,
  devops,
}

extension AgentRoleX on AgentRole {
  String get id => name;

  String get label => switch (this) {
    AgentRole.orchestrator => 'Orchestrator',
    AgentRole.supervisor => 'Supervisor',
    AgentRole.requirements => 'Requirements',
    AgentRole.architect => 'Architect',
    AgentRole.researcher => 'Researcher',
    AgentRole.backend => 'Backend',
    AgentRole.frontend => 'Frontend',
    AgentRole.qa => 'QA',
    AgentRole.debugger => 'Debugger',
    AgentRole.docs => 'Docs',
    AgentRole.devops => 'DevOps',
  };

  AgentPhase get phase => switch (this) {
    AgentRole.orchestrator || AgentRole.supervisor => AgentPhase.discovery,
    AgentRole.requirements ||
    AgentRole.architect ||
    AgentRole.researcher => AgentPhase.design,
    AgentRole.backend || AgentRole.frontend => AgentPhase.implementation,
    AgentRole.qa || AgentRole.debugger => AgentPhase.verification,
    AgentRole.docs || AgentRole.devops => AgentPhase.delivery,
  };
}

/// Resolves a role from its lowercase engine id (`supervisor`, `backend`, ...).
AgentRole? agentRoleFromId(String id) {
  final normalized = id.trim().toLowerCase();
  for (final role in AgentRole.values) {
    if (role.name == normalized) return role;
  }
  return null;
}

/// Human label for a role id, falling back to a title-cased raw string.
String agentRoleLabel(String id) {
  final role = agentRoleFromId(id);
  if (role != null) return role.label;
  if (id.isEmpty) return 'Agent';
  return '${id[0].toUpperCase()}${id.substring(1)}';
}

/// A registered router model exposed by `GET /api/models`.
@immutable
class RouterModel {
  const RouterModel({
    required this.id,
    required this.label,
    required this.modelName,
    required this.tier,
    this.provider = '',
    this.providerId = '',
    this.providerName = '',
    this.providerType = '',
    this.baseURL = '',
    this.isLocalOllama = false,
    this.isFavorite = false,
    this.contextWindow,
    this.reasoningEffort = 'auto',
  });

  final String id;
  final String label;
  final String modelName;
  final String tier;

  /// Legacy backend `provider` string (often the provider type).
  final String provider;

  /// Stable provider identity used for grouping (`openrouter`, `google`,
  /// a custom provider slug, ...). Falls back to [provider] when the
  /// backend does not send one explicitly.
  final String providerId;

  /// Human-facing provider name (`OpenRouter`, `Local Ollama`, ...).
  final String providerName;

  /// Provider transport/kind (`openai-compatible`, `google`, `ollama`).
  final String providerType;

  /// Base endpoint URL preview (never carries credentials).
  final String baseURL;
  final bool isLocalOllama;

  /// Starred/favorite flag. Backend metadata wins when present; the
  /// controller overlays locally persisted favorites on top.
  final bool isFavorite;
  final int? contextWindow;

  /// Per-model default reasoning (`auto|low|medium|high`); applies when a
  /// specialist role's own effort is `auto`.
  final String reasoningEffort;

  String get displayLabel => label.isNotEmpty ? label : id;

  RouterModel copyWith({
    String? id,
    String? label,
    String? modelName,
    String? tier,
    String? provider,
    String? providerId,
    String? providerName,
    String? providerType,
    String? baseURL,
    bool? isLocalOllama,
    bool? isFavorite,
    int? contextWindow,
    String? reasoningEffort,
  }) {
    return RouterModel(
      id: id ?? this.id,
      label: label ?? this.label,
      modelName: modelName ?? this.modelName,
      tier: tier ?? this.tier,
      provider: provider ?? this.provider,
      providerId: providerId ?? this.providerId,
      providerName: providerName ?? this.providerName,
      providerType: providerType ?? this.providerType,
      baseURL: baseURL ?? this.baseURL,
      isLocalOllama: isLocalOllama ?? this.isLocalOllama,
      isFavorite: isFavorite ?? this.isFavorite,
      contextWindow: contextWindow ?? this.contextWindow,
      reasoningEffort: reasoningEffort ?? this.reasoningEffort,
    );
  }

  factory RouterModel.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] ?? json['modelId'] ?? json['name'] ?? '').toString();
    final modelName = (json['modelName'] ?? json['model'] ?? json['name'] ?? id)
        .toString();
    final provider = (json['provider'] ?? '').toString();
    final providerId = (json['providerId'] ?? provider).toString();
    final providerType = (json['providerType'] ?? json['type'] ?? provider)
        .toString();
    final isLocal =
        json['isLocalOllama'] == true ||
        id == kLocalOllamaModelId ||
        provider.toLowerCase() == 'ollama' ||
        providerId.toLowerCase() == 'ollama' ||
        providerType.toLowerCase() == 'ollama';
    final isFavorite =
        json['isFavorite'] == true ||
        json['favorite'] == true ||
        json['starred'] == true;
    return RouterModel(
      id: id.isEmpty ? modelName : id,
      label: (json['label'] ?? json['name'] ?? id).toString(),
      modelName: modelName,
      tier: (json['tier'] ?? '').toString(),
      provider: provider,
      providerId: providerId,
      providerName: (json['providerName'] ?? json['providerLabel'] ?? '')
          .toString(),
      providerType: providerType,
      baseURL: (json['baseURL'] ?? json['baseUrl'] ?? json['base_url'] ?? '')
          .toString(),
      isLocalOllama: isLocal,
      isFavorite: isFavorite,
      contextWindow: json['contextWindow'] is num
          ? (json['contextWindow'] as num).toInt()
          : null,
      reasoningEffort: (json['reasoningEffort'] ?? 'auto').toString(),
    );
  }
}

/// Catalog of registered models plus the current active override (if any).
@immutable
class ModelCatalog {
  const ModelCatalog({required this.models, this.activeOverrideId});

  final List<RouterModel> models;
  final String? activeOverrideId;
}

/// Payload for `POST /api/models/register` (custom 3rd-party / local model).
@immutable
class ModelRegistrationDraft {
  const ModelRegistrationDraft({
    required this.id,
    required this.label,
    required this.provider,
    required this.modelName,
    this.baseURL,
    this.apiKeyEnv,
    this.apiKey,
    this.tier = 'coding',
    this.reasoningEffort,
    this.isLocalOllama = false,
    this.providerId = '',
    this.providerName = '',
    this.providerType = '',
  });

  final String id;
  final String label;
  final String provider;
  final String modelName;
  final String? baseURL;
  final String? apiKeyEnv;
  final String? apiKey;
  final String tier;

  /// Provider identity/display name/type for grouping. Empty values are
  /// omitted from the register payload (backend derives its own).
  final String providerId;
  final String providerName;
  final String providerType;

  /// Per-model default reasoning effort (`low|medium|high`), or null to
  /// omit it (backend then applies its own default).
  final String? reasoningEffort;
  final bool isLocalOllama;

  RouterModel toRouterModel() => RouterModel(
    id: id,
    label: label,
    modelName: modelName,
    tier: tier,
    provider: provider,
    providerId: providerId.isNotEmpty ? providerId : provider,
    providerName: providerName,
    providerType: providerType.isNotEmpty ? providerType : provider,
    baseURL: baseURL ?? '',
    isLocalOllama: isLocalOllama,
    reasoningEffort: reasoningEffort ?? 'auto',
  );
}

/// One model offered by a provider, from `POST /api/models/discover`.
/// Not yet registered — the user picks which ones to register.
@immutable
class DiscoveredModel {
  const DiscoveredModel({
    required this.id,
    required this.label,
    this.contextLength,
  });

  final String id;
  final String label;
  final int? contextLength;

  factory DiscoveredModel.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] ?? json['name'] ?? '').toString();
    final rawContext = json['contextLength'] ?? json['context_length'];
    return DiscoveredModel(
      id: id,
      label: (json['label'] ?? json['name'] ?? id).toString(),
      contextLength: rawContext is num ? rawContext.toInt() : null,
    );
  }
}

/// Payload for `POST /api/models/discover`. The key (when given) is sent
/// once to the local backend over loopback and never logged client-side.
@immutable
class ProviderDiscoveryDraft {
  const ProviderDiscoveryDraft({
    required this.providerType,
    this.baseUrl,
    this.apiKey,
    this.apiKeyEnv,
  });

  /// `openai-compatible | google | ollama`.
  final String providerType;
  final String? baseUrl;
  final String? apiKey;
  final String? apiKeyEnv;
}

/// Result of `POST /api/models/:id/test`.
@immutable
class ModelConnectionTestResult {
  const ModelConnectionTestResult({
    required this.ok,
    required this.modelId,
    this.latencyMs,
    this.message,
  });

  final bool ok;
  final String modelId;
  final int? latencyMs;
  final String? message;
}

/// Per-role model pin and reasoning-effort assignment from `GET /api/agents/roles`.
@immutable
class AgentRoleAssignment {
  const AgentRoleAssignment({
    required this.role,
    required this.title,
    this.pinnedModelId,
    this.reasoningEffort = ReasoningEffort.auto,
    this.effectiveModelId,
    this.effectiveModelName,
  });

  final AgentRole role;
  final String title;
  final String? pinnedModelId;
  final ReasoningEffort reasoningEffort;
  final String? effectiveModelId;
  final String? effectiveModelName;

  factory AgentRoleAssignment.fromJson(
    Map<String, dynamic> json,
    AgentRole role,
  ) {
    final pinned =
        (json['pinnedModel'] ?? json['pinnedModelId'] ?? json['modelId'])
            ?.toString();
    return AgentRoleAssignment(
      role: role,
      title: (json['title'] ?? json['label'] ?? role.label).toString(),
      pinnedModelId: (pinned == null || pinned.isEmpty) ? null : pinned,
      reasoningEffort: reasoningEffortFromString(
        json['reasoningEffort']?.toString(),
      ),
      effectiveModelId:
          json['effectiveModel']?.toString() ??
          json['effectiveModelId']?.toString(),
      effectiveModelName: json['effectiveModelName']?.toString(),
    );
  }
}

/// Engine id for the local-first Ollama preset (from `GET /api/models`).
const String kLocalOllamaModelId = 'local-ollama';
