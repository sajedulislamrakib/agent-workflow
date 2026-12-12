import 'agent_role.dart';

/// One connected provider and the models registered under it.
///
/// Pure domain value: built from `GET /api/models` rows by
/// [groupModelsByProvider] so Settings tiles, the provider explorer, and
/// the chat model selector all share exactly one grouping rule.
class ProviderGroup {
  const ProviderGroup({
    required this.id,
    required this.name,
    required this.type,
    required this.baseURL,
    required this.models,
  });

  /// Stable grouping key (provider id slug).
  final String id;

  /// Display name (`Local Ollama`, `Google Gemini`, `OpenRouter`, ...).
  final String name;

  /// Provider kind (`openai-compatible`, `google`, `ollama`, ...).
  final String type;

  /// First non-empty base URL among the group's models (preview only).
  final String baseURL;

  final List<RouterModel> models;

  int get modelCount => models.length;
  int get favoriteCount => models.where((m) => m.isFavorite).length;
  bool get isLocalOllama =>
      type.toLowerCase() == 'ollama' || models.any((m) => m.isLocalOllama);
  RouterModel? get firstModel => models.isEmpty ? null : models.first;
}

/// Well-known provider display names keyed by lowercase provider slug.
const Map<String, String> kKnownProviderNames = {
  'ollama': 'Local Ollama',
  'google': 'Google Gemini',
  'gemini': 'Google Gemini',
  'openrouter': 'OpenRouter',
  'tokenharbor': 'TokenHarbor',
  'openai': 'OpenAI',
  'openai-compatible': 'OpenAI-compatible',
  'groq': 'Groq',
  'anthropic': 'Anthropic',
  'deepseek': 'DeepSeek',
  'inferx': 'InferX',
};

/// Default base URL preview per provider type when the backend row has none.
String defaultBaseUrlForProviderType(String type) => switch (type
    .toLowerCase()) {
  'ollama' => 'http://localhost:11434/v1',
  'google' || 'gemini' => 'https://generativelanguage.googleapis.com/v1beta',
  'openrouter' => 'https://openrouter.ai/api/v1',
  _ => '',
};

/// Resolves the provider slug a model belongs to. Prefers explicit
/// backend fields, then the legacy `provider` string, then the model id
/// prefix (`openrouter-coder` -> `openrouter`) for rows that only carry a
/// type such as `openai-compatible`.
String providerKeyFor(RouterModel model) {
  if (model.isLocalOllama || model.id == kLocalOllamaModelId) return 'ollama';
  final explicit = model.providerId.trim().toLowerCase();
  if (explicit.isNotEmpty && explicit != 'openai-compatible') return explicit;
  final fromName = model.providerName.trim().toLowerCase();
  if (fromName.isNotEmpty && fromName != 'openai-compatible') {
    return fromName.replaceAll(RegExp(r'\s+'), '-');
  }
  final fromId = _providerSlugFromModelId(model.id);
  if (explicit.isNotEmpty && fromId != null) return fromId;
  if (explicit.isNotEmpty) return explicit;
  final legacy = model.provider.trim().toLowerCase();
  if (legacy.isNotEmpty && legacy != 'openai-compatible') return legacy;
  return fromId ?? (legacy.isEmpty ? 'custom' : legacy);
}

/// Display name for the group [providerKeyFor] resolves [model] into.
String providerNameFor(RouterModel model) {
  if (model.providerName.trim().isNotEmpty) return model.providerName.trim();
  final key = providerKeyFor(model);
  return kKnownProviderNames[key] ?? _titleCase(key);
}

/// Provider kind (`ollama` / `google` / `openai-compatible` / ...).
String providerTypeFor(RouterModel model) {
  if (model.isLocalOllama || model.id == kLocalOllamaModelId) return 'ollama';
  const transports = {'google', 'ollama', 'openai-compatible'};
  final type = model.providerType.trim().toLowerCase();
  if (transports.contains(type)) return type;
  final legacy = model.provider.trim().toLowerCase();
  if (legacy == 'google' || legacy == 'gemini') return 'google';
  if (legacy == 'ollama') return 'ollama';
  final key = providerKeyFor(model);
  if (key == 'google' || key == 'gemini') return 'google';
  return 'openai-compatible';
}

/// Groups [models] by connected provider.
///
/// Group order: local Ollama first, then well-known cloud providers,
/// then custom providers alphabetically. Models keep catalog order
/// inside each group.
List<ProviderGroup> groupModelsByProvider(List<RouterModel> models) {
  final byKey = <String, List<RouterModel>>{};
  for (final model in models) {
    byKey.putIfAbsent(providerKeyFor(model), () => []).add(model);
  }
  final groups = [
    for (final entry in byKey.entries)
      ProviderGroup(
        id: entry.key,
        name: providerNameFor(entry.value.first),
        type: providerTypeFor(entry.value.first),
        baseURL: _firstBaseUrl(entry.value),
        models: List.unmodifiable(entry.value),
      ),
  ];
  groups.sort((a, b) {
    final rank = _providerRank(a.id).compareTo(_providerRank(b.id));
    return rank != 0
        ? rank
        : a.name.toLowerCase().compareTo(b.name.toLowerCase());
  });
  return groups;
}

/// Fuzzy search across model label, id, model name, and provider
/// name/type. Every whitespace-separated token must match (substring or
/// subsequence), so `gemini flash` and `opnrouter cld` both work.
bool modelMatchesSearch(RouterModel model, String query) {
  final tokens = query
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((t) => t.isNotEmpty)
      .toList(growable: false);
  if (tokens.isEmpty) return true;
  final haystacks = [
    model.displayLabel.toLowerCase(),
    model.id.toLowerCase(),
    model.modelName.toLowerCase(),
    providerNameFor(model).toLowerCase(),
    providerTypeFor(model).toLowerCase(),
    model.provider.toLowerCase(),
  ];
  return tokens.every(
    (token) =>
        haystacks.any((h) => h.contains(token) || _isSubsequence(token, h)),
  );
}

bool _isSubsequence(String needle, String haystack) {
  var i = 0;
  for (var j = 0; j < haystack.length && i < needle.length; j++) {
    if (haystack[j] == needle[i]) i++;
  }
  return i == needle.length;
}

String? _providerSlugFromModelId(String id) {
  final lower = id.toLowerCase();
  for (final slug in kKnownProviderNames.keys) {
    if (lower == slug ||
        lower.startsWith('$slug-') ||
        lower.startsWith('${slug}_')) {
      return slug == 'gemini' ? 'google' : slug;
    }
  }
  return null;
}

String _firstBaseUrl(List<RouterModel> models) {
  for (final model in models) {
    if (model.baseURL.trim().isNotEmpty) return model.baseURL.trim();
  }
  final type = providerTypeFor(models.first);
  return defaultBaseUrlForProviderType(type);
}

int _providerRank(String key) => switch (key) {
  'ollama' => 0,
  'google' => 1,
  'openrouter' => 2,
  'tokenharbor' => 3,
  _ => 4,
};

String _titleCase(String slug) {
  if (slug.isEmpty) return 'Custom Provider';
  return slug
      .split('-')
      .map(
        (part) => part.isEmpty
            ? part
            : '${part[0].toUpperCase()}${part.substring(1)}',
      )
      .join(' ');
}
