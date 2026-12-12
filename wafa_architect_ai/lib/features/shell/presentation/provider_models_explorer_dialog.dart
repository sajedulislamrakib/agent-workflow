import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../engine/application/model_router_controller.dart';
import '../../engine/domain/agent_role.dart';
import '../../engine/domain/provider_grouping.dart';

/// Opens the multi-provider models explorer (Settings → provider tile).
Future<void> showProviderModelsExplorerDialog(
  BuildContext context, {
  String? initialProviderId,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) =>
        ProviderModelsExplorerDialog(initialProviderId: initialProviderId),
  );
}

/// Dedicated provider models interface: every connected provider sits
/// side-by-side behind filter pills, with live search by model
/// name/id/provider, per-model tier + reasoning configuration, and
/// favorite starring. Rows also pin the model for chat on tap.
class ProviderModelsExplorerDialog extends ConsumerStatefulWidget {
  const ProviderModelsExplorerDialog({super.key, this.initialProviderId});

  final String? initialProviderId;

  @override
  ConsumerState<ProviderModelsExplorerDialog> createState() =>
      _ProviderModelsExplorerDialogState();
}

class _ProviderModelsExplorerDialogState
    extends ConsumerState<ProviderModelsExplorerDialog> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  /// Selected provider group id; empty means "All providers".
  late String _providerFilter = widget.initialProviderId ?? '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final colors = context.wafaColors;
    final state = ref.watch(modelRouterControllerProvider);
    final notifier = ref.read(modelRouterControllerProvider.notifier);
    final groups = groupModelsByProvider(state.models);

    if (_providerFilter.isNotEmpty &&
        !groups.any((g) => g.id == _providerFilter)) {
      _providerFilter = '';
    }

    final visibleGroups = [
      for (final group in groups)
        if (_providerFilter.isEmpty || group.id == _providerFilter)
          ProviderGroup(
            id: group.id,
            name: group.name,
            type: group.type,
            baseURL: group.baseURL,
            models: [
              for (final m in group.models)
                if (modelMatchesSearch(m, _query)) m,
            ],
          ),
    ].where((g) => g.models.isNotEmpty).toList();
    final entries = _explorerEntries(visibleGroups);

    return WafaModalShell(
      icon: LucideIcons.layers,
      title: 'Provider Models',
      subtitle:
          'Search, star, and configure models across every connected provider.',
      width: 760,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WafaSearchField(
            controller: _search,
            placeholder: 'Search models, ids, providers…',
            semanticLabel: 'Search models',
            onChanged: (value) => setState(() => _query = value),
          ),
          SizedBox(height: metrics.sp12),
          Wrap(
            spacing: metrics.sp8,
            runSpacing: metrics.sp8,
            children: [
              WafaChip(
                label: 'All Providers',
                tone: _providerFilter.isEmpty
                    ? WafaChipTone.sky
                    : WafaChipTone.neutral,
                onTap: () => setState(() => _providerFilter = ''),
              ),
              for (final group in groups)
                WafaChip(
                  label: '${group.name} (${group.modelCount})',
                  tone: _providerFilter == group.id
                      ? WafaChipTone.sky
                      : WafaChipTone.neutral,
                  onTap: () => setState(() => _providerFilter = group.id),
                ),
            ],
          ),
          SizedBox(height: metrics.sp16),
          if (state.models.isEmpty)
            Text(
              state.isLoading
                  ? 'Loading registered models…'
                  : 'No models registered yet. Add a provider to get started.',
              style: typo.small,
            )
          else if (visibleGroups.isEmpty)
            Text('No models match "$_query".', style: typo.small)
          else
            // Lazy list: the live engine can register hundreds of models;
            // building every configure-row eagerly would jank on open and
            // on each search keystroke.
            SizedBox(
              height: ((MediaQuery.sizeOf(context).height * 0.82) - 320).clamp(
                180.0,
                520.0,
              ),
              child: ListView.builder(
                padding: EdgeInsets.zero,
                itemCount: entries.length,
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  return switch (entry) {
                    _ExplorerGroupHeader(:final group) => Padding(
                      padding: EdgeInsets.only(bottom: metrics.sp8),
                      child: Text(
                        '${group.name.toUpperCase()} · ${group.modelCount}',
                        style: typo.sectionLabel.copyWith(
                          color: colors.textMuted,
                        ),
                      ),
                    ),
                    _ExplorerModelRowEntry(:final model) => Padding(
                      padding: EdgeInsets.only(bottom: metrics.sp8),
                      child: _ExplorerModelRow(
                        model: model,
                        active: model.id == state.activeOverrideId,
                        testing: state.testingModelId == model.id,
                        busy: state.isBusy,
                        onSelect: () => notifier.selectModel(model.id),
                        onToggleFavorite: () =>
                            notifier.toggleFavorite(model.id),
                        onTest: () => notifier.testModel(model.id),
                        onDelete:
                            model.isLocalOllama ||
                                model.id == kLocalOllamaModelId
                            ? null
                            : () => notifier.deleteModel(model.id),
                        onTierChanged: (tier) => notifier
                            .updateModelConfiguration(model.id, tier: tier),
                        onEffortChanged: (effort) =>
                            notifier.updateModelConfiguration(
                              model.id,
                              reasoningEffort: effort,
                            ),
                      ),
                    ),
                  };
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// Flat lazy-list entries for the explorer (group headers + model rows).
sealed class _ExplorerEntry {
  const _ExplorerEntry();
}

class _ExplorerGroupHeader extends _ExplorerEntry {
  const _ExplorerGroupHeader(this.group);
  final ProviderGroup group;
}

class _ExplorerModelRowEntry extends _ExplorerEntry {
  const _ExplorerModelRowEntry(this.model);
  final RouterModel model;
}

List<_ExplorerEntry> _explorerEntries(List<ProviderGroup> groups) => [
  for (final group in groups) ...[
    _ExplorerGroupHeader(group),
    for (final model in group.models) _ExplorerModelRowEntry(model),
  ],
];

class _ExplorerModelRow extends StatelessWidget {
  const _ExplorerModelRow({
    required this.model,
    required this.active,
    required this.testing,
    required this.busy,
    required this.onSelect,
    required this.onToggleFavorite,
    required this.onTest,
    this.onDelete,
    required this.onTierChanged,
    required this.onEffortChanged,
  });

  final RouterModel model;
  final bool active;
  final bool testing;
  final bool busy;
  final VoidCallback onSelect;
  final VoidCallback onToggleFavorite;
  final VoidCallback onTest;
  final VoidCallback? onDelete;
  final ValueChanged<String> onTierChanged;
  final ValueChanged<ReasoningEffort> onEffortChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Semantics(
      button: true,
      label: 'Use ${model.displayLabel}',
      child: InkWell(
        onTap: busy ? null : onSelect,
        borderRadius: BorderRadius.circular(metrics.radiusSmall),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: metrics.sp12,
            vertical: metrics.sp8,
          ),
          decoration: BoxDecoration(
            color: colors.bgSurface,
            borderRadius: BorderRadius.circular(metrics.radiusSmall),
            border: Border.all(
              color: active ? colors.accentSky : colors.borderSubtle,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  WafaButton(
                    variant: WafaButtonVariant.icon,
                    compact: true,
                    icon: model.isFavorite
                        ? LucideIcons.star
                        : LucideIcons.star,
                    tooltip: model.isFavorite
                        ? 'Remove from favorites'
                        : 'Add to favorites',
                    semanticLabel: model.isFavorite
                        ? 'Unstar ${model.displayLabel}'
                        : 'Star ${model.displayLabel}',
                    foregroundOverride: model.isFavorite
                        ? colors.accentAmber
                        : colors.textMuted,
                    onPressed: busy ? null : onToggleFavorite,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          model.displayLabel,
                          style: typo.small.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          model.modelName == model.id
                              ? model.id
                              : '${model.modelName} · ${model.id}',
                          style: typo.codeSmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  if (active) WafaChip(label: 'Active', tone: WafaChipTone.sky),
                  SizedBox(width: metrics.sp8),
                  WafaButton(
                    variant: WafaButtonVariant.secondary,
                    compact: true,
                    icon: LucideIcons.plug,
                    label: testing ? 'Testing…' : 'Test',
                    semanticLabel: 'Test ${model.displayLabel}',
                    onPressed: busy || testing ? null : onTest,
                  ),
                  if (onDelete != null) ...[
                    SizedBox(width: metrics.sp4),
                    WafaButton(
                      variant: WafaButtonVariant.icon,
                      compact: true,
                      icon: LucideIcons.trash2,
                      tooltip: 'Delete model',
                      semanticLabel: 'Delete ${model.displayLabel}',
                      foregroundOverride: colors.statusError,
                      onPressed: busy ? null : onDelete,
                    ),
                  ],
                ],
              ),
              SizedBox(height: metrics.sp8),
              Wrap(
                spacing: metrics.sp4,
                runSpacing: metrics.sp4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('Tier', style: typo.micro),
                  for (final t in const ['fast', 'coding', 'architect'])
                    WafaChip(
                      label: t,
                      tone: t == model.tier
                          ? WafaChipTone.sky
                          : WafaChipTone.neutral,
                      onTap: busy || t == model.tier
                          ? null
                          : () => onTierChanged(t),
                    ),
                  SizedBox(width: metrics.sp8),
                  Text('Reasoning', style: typo.micro),
                  for (final e in ReasoningEffort.values)
                    WafaChip(
                      label: e.label,
                      tone: e.apiValue == model.reasoningEffort
                          ? WafaChipTone.sky
                          : WafaChipTone.neutral,
                      onTap: busy || e.apiValue == model.reasoningEffort
                          ? null
                          : () => onEffortChanged(e),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
