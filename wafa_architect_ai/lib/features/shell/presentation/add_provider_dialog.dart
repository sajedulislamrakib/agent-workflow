import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../engine/application/model_router_controller.dart';
import '../../engine/domain/agent_role.dart';
import 'discovered_model_row.dart';

/// Kilo-style "Add custom provider" popup: enter provider coordinates,
/// auto-fetch every model it offers, then multi-register the selection
/// with a per-model tier and reasoning effort.
class AddProviderDialog extends ConsumerStatefulWidget {
  const AddProviderDialog({super.key});

  @override
  ConsumerState<AddProviderDialog> createState() => _AddProviderDialogState();
}

class _AddProviderDialogState extends ConsumerState<AddProviderDialog> {
  static const _providerTypes = [
    ('openai-compatible', 'OpenAI-compatible'),
    ('google', 'Google Gemini'),
    ('ollama', 'Ollama (local)'),
  ];
  final _providerId = TextEditingController();
  final _providerName = TextEditingController();
  final _baseUrl = TextEditingController();
  final _apiKeyEnv = TextEditingController();
  final _apiKey = TextEditingController();

  String _type = 'openai-compatible';
  Set<String> _selected = {};
  final Map<String, String> _tierByModel = {};
  final Map<String, ReasoningEffort> _effortByModel = {};
  bool _discoveredOnce = false;

  @override
  void dispose() {
    for (final c in [
      _providerId,
      _providerName,
      _baseUrl,
      _apiKeyEnv,
      _apiKey,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  static String _slugify(String raw) {
    final slug = raw
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9_-]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return slug.isEmpty ? 'custom-model' : slug;
  }

  String get _baseUrlHint => switch (_type) {
    'google' => 'https://generativelanguage.googleapis.com/v1beta',
    'ollama' => 'http://localhost:11434/v1',
    _ => 'https://api.openai.com/v1',
  };

  Future<void> _discover() async {
    final notifier = ref.read(modelRouterControllerProvider.notifier);
    final ok = await notifier.discoverProviderModels(
      ProviderDiscoveryDraft(
        providerType: _type,
        baseUrl: _baseUrl.text.trim().isEmpty ? null : _baseUrl.text.trim(),
        apiKey: _apiKey.text.trim().isEmpty ? null : _apiKey.text.trim(),
        apiKeyEnv: _apiKeyEnv.text.trim().isEmpty
            ? null
            : _apiKeyEnv.text.trim(),
      ),
    );
    if (!ok || !mounted) return;
    final state = ref.read(modelRouterControllerProvider);
    final registeredNames = state.models.map((m) => m.modelName).toSet();
    setState(() {
      _discoveredOnce = true;
      _selected = {
        for (final m in state.discoveredProviderModels)
          if (!registeredNames.contains(m.id)) m.id,
      };
      for (final m in state.discoveredProviderModels) {
        _tierByModel.putIfAbsent(m.id, () => 'coding');
        _effortByModel.putIfAbsent(m.id, () => ReasoningEffort.auto);
      }
    });
  }

  Future<void> _registerSelected(List<DiscoveredModel> selected) async {
    final providerId = _providerId.text.trim().isEmpty
        ? (_type == 'google'
              ? 'google'
              : _type == 'ollama'
              ? 'ollama'
              : 'custom')
        : _providerId.text.trim();
    final providerName = _providerName.text.trim().isEmpty
        ? providerId
        : _providerName.text.trim();
    final isOllama = _type == 'ollama';
    final baseUrl = _baseUrl.text.trim().isEmpty
        ? (isOllama ? 'http://localhost:11434/v1' : null)
        : _baseUrl.text.trim();

    final drafts = [
      for (final model in selected)
        ModelRegistrationDraft(
          id: _slugify('$providerId-${model.id}'),
          label: model.label == model.id
              ? (providerName == providerId
                    ? model.id
                    : '$providerName ${model.id}')
              : model.label,
          provider: _type == 'google' ? 'google' : 'openai-compatible',
          providerId: providerId,
          providerName: providerName,
          providerType: _type,
          modelName: model.id,
          baseURL: baseUrl,
          apiKeyEnv: isOllama
              ? null
              : (_apiKeyEnv.text.trim().isEmpty
                    ? null
                    : _apiKeyEnv.text.trim()),
          apiKey: isOllama
              ? null
              : (_apiKey.text.trim().isEmpty ? null : _apiKey.text.trim()),
          tier: _tierByModel[model.id] ?? 'coding',
          reasoningEffort:
              (_effortByModel[model.id] ?? ReasoningEffort.auto).apiValue,
          isLocalOllama: isOllama,
        ),
    ];

    final count = await ref
        .read(modelRouterControllerProvider.notifier)
        .registerModelsBatch(drafts);
    if (count > 0 && mounted) Navigator.of(context).pop();
  }

  void _switchType(String type) {
    if (type == _type) return;
    setState(() {
      _type = type;
      _selected = {};
      _tierByModel.clear();
      _effortByModel.clear();
      _discoveredOnce = false;
    });
    ref.read(modelRouterControllerProvider.notifier).clearProviderDiscovery();
  }

  @override
  Widget build(BuildContext context) {
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final state = ref.watch(modelRouterControllerProvider);
    final busy = state.isBusy || state.isDiscovering;
    final selectedModels = [
      for (final m in state.discoveredProviderModels)
        if (_selected.contains(m.id)) m,
    ];

    return WafaModalShell(
      icon: LucideIcons.plus,
      title: 'Add custom provider',
      subtitle:
          'Discover every model your provider offers, then register '
          'the ones you want — no restart required.',
      width: 560,
      actions: [
        WafaButton(
          variant: WafaButtonVariant.secondary,
          label: 'Cancel',
          onPressed: busy ? null : () => Navigator.of(context).pop(),
        ),
        WafaButton(
          variant: WafaButtonVariant.primary,
          icon: LucideIcons.plus,
          label: state.isBusy
              ? 'Registering…'
              : 'Register ${selectedModels.length} model(s)',
          semanticLabel: 'Register selected models',
          onPressed: busy || selectedModels.isEmpty
              ? null
              : () => _registerSelected(selectedModels),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: metrics.sp8,
            runSpacing: metrics.sp8,
            children: [
              for (final (value, label) in _providerTypes)
                WafaChip(
                  label: label,
                  tone: value == _type
                      ? WafaChipTone.sky
                      : WafaChipTone.neutral,
                  onTap: busy ? null : () => _switchType(value),
                ),
            ],
          ),
          SizedBox(height: metrics.sp12),
          Row(
            children: [
              Expanded(
                child: WafaLabeledField(
                  label: 'PROVIDER ID',
                  controller: _providerId,
                  hintText: 'openrouter',
                ),
              ),
              SizedBox(width: metrics.sp12),
              Expanded(
                child: WafaLabeledField(
                  label: 'DISPLAY NAME',
                  controller: _providerName,
                  hintText: 'OpenRouter',
                ),
              ),
            ],
          ),
          SizedBox(height: metrics.sp12),
          WafaLabeledField(
            label: 'BASE URL',
            controller: _baseUrl,
            hintText: _baseUrlHint,
          ),
          SizedBox(height: metrics.sp12),
          Row(
            children: [
              Expanded(
                child: WafaLabeledField(
                  label: 'API KEY ENV VAR (PREFERRED)',
                  controller: _apiKeyEnv,
                  hintText: 'OPENAI_API_KEY',
                ),
              ),
              SizedBox(width: metrics.sp12),
              Expanded(
                child: WafaLabeledField(
                  label: 'API KEY',
                  controller: _apiKey,
                  hintText: 'sk-… (optional)',
                  obscureText: true,
                ),
              ),
            ],
          ),
          SizedBox(height: metrics.sp20),
          Row(
            children: [
              Expanded(child: Text('OFFERED MODELS', style: typo.sectionLabel)),
              WafaButton(
                variant: WafaButtonVariant.primary,
                compact: true,
                icon: LucideIcons.radar,
                label: state.isDiscovering ? 'Discovering…' : 'Discover models',
                semanticLabel: 'Discover models from provider',
                onPressed: busy ? null : _discover,
              ),
            ],
          ),
          SizedBox(height: metrics.sp8),
          if (state.discoveredProviderModels.isEmpty)
            Text(
              _discoveredOnce
                  ? 'Provider returned no models for this base URL.'
                  : 'Enter the provider coordinates and run discovery. '
                        'Leave Base URL empty to use the default for this type.',
              style: typo.small,
            )
          else
            for (final model in state.discoveredProviderModels) ...[
              DiscoveredModelRow(
                model: model,
                selected: _selected.contains(model.id),
                tier: _tierByModel[model.id] ?? 'coding',
                effort: _effortByModel[model.id] ?? ReasoningEffort.auto,
                onSelectedChanged: (value) => setState(() {
                  if (value) {
                    _selected.add(model.id);
                  } else {
                    _selected.remove(model.id);
                  }
                }),
                onTierChanged: (tier) =>
                    setState(() => _tierByModel[model.id] = tier),
                onEffortChanged: (effort) =>
                    setState(() => _effortByModel[model.id] = effort),
              ),
              SizedBox(height: metrics.sp8),
            ],
        ],
      ),
    );
  }
}
