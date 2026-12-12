import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../engine/application/engine_controller.dart';
import '../../engine/application/model_router_controller.dart';
import '../../engine/domain/agent_role.dart';
import '../../engine/domain/provider_grouping.dart';
import 'add_provider_dialog.dart';
import 'provider_models_explorer_dialog.dart';

/// "AI Providers" settings pane (Kilo-style minimal layout).
///
/// Shows only connected providers as compact rows — avatar, name, type,
/// model count — with an expand chevron that opens the provider explorer
/// and a remove action. Active-model selection lives in the title-bar
/// popover and per-role pins live in Specialist Agent Roles, so no chip
/// wall is rendered here. "+ Add AI Provider" opens the existing
/// discover-then-register `AddProviderDialog` flow.
class SettingsModelsSection extends ConsumerStatefulWidget {
  const SettingsModelsSection({super.key});

  @override
  ConsumerState<SettingsModelsSection> createState() =>
      _SettingsModelsSectionState();
}

class _SettingsModelsSectionState extends ConsumerState<SettingsModelsSection> {
  final Set<String> _expanded = {};

  void _toggleExpanded(String id) {
    setState(() {
      if (!_expanded.remove(id)) _expanded.add(id);
    });
  }

  Future<void> _confirmRemoveProvider(
    BuildContext context,
    ProviderGroup group,
  ) async {
    // NOTE: Material AlertDialog measures its actions bar with intrinsic
    // sizing (IntrinsicWidth/OverflowBar), which crashes on LayoutBuilder
    // descendants. WafaModalShell never measures intrinsics, so the
    // confirmation uses the design-system shell like every other dialog.
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => WafaModalShell(
        icon: LucideIcons.trash2,
        title: 'Remove ${group.name}?',
        subtitle: 'This deletes ${group.modelCount} registered model(s) for '
            '${group.name}. Built-in presets are kept.',
        width: 420,
        actions: [
          WafaButton(
            variant: WafaButtonVariant.secondary,
            compact: true,
            label: 'Cancel',
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          WafaButton(
            variant: WafaButtonVariant.primary,
            compact: true,
            foregroundOverride: context.wafaColors.bgBase,
            label: 'Remove Provider',
            semanticLabel: 'Confirm remove ${group.name}',
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
        child: const SizedBox.shrink(),
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(modelRouterControllerProvider.notifier).deleteProviderModels(
      [for (final m in group.models) m.id],
    );
  }

  void _openAddProvider() {
    showDialog<void>(
      context: context,
      builder: (_) => const AddProviderDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final state = ref.watch(modelRouterControllerProvider);
    final groups = groupModelsByProvider(state.models);

    final engineConnected = ref.watch(
      engineControllerProvider.select((e) => e.isConnected),
    );
    final modelCount = state.models.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Engine identity card (mirrors the reference's account header):
        // live connection status + endpoint, real model count, no billing.
        Container(
          padding: EdgeInsets.all(metrics.sp16),
          decoration: BoxDecoration(
            color: colors.bgSurface,
            borderRadius: BorderRadius.circular(metrics.radiusMedium),
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: metrics.sp32,
                    height: metrics.sp32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colors.bgElevated,
                      borderRadius: BorderRadius.circular(metrics.radiusSmall),
                      border: Border.all(color: colors.borderSubtle),
                    ),
                    child: Icon(
                      LucideIcons.cpu,
                      size: metrics.iconSm,
                      color: colors.accentSky,
                    ),
                  ),
                  SizedBox(width: metrics.sp12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Local Engine',
                          style: typo.small.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'localhost:3333 · LangGraph orchestrator',
                          style: typo.micro.copyWith(
                            color: colors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Semantics(
                    label: engineConnected
                        ? 'Engine connected'
                        : 'Engine offline',
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: metrics.sp8,
                        vertical: metrics.sp4,
                      ),
                      decoration: BoxDecoration(
                        color: engineConnected
                            ? colors.tintFill(colors.statusSuccess)
                            : colors.tintFill(colors.statusError),
                        borderRadius:
                            BorderRadius.circular(metrics.radiusSmall),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: metrics.sp8,
                            height: metrics.sp8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: engineConnected
                                  ? colors.statusSuccess
                                  : colors.statusError,
                            ),
                          ),
                          SizedBox(width: metrics.sp4),
                          Text(
                            engineConnected ? 'Connected' : 'Offline',
                            style: typo.micro.copyWith(
                              color: engineConnected
                                  ? colors.statusSuccess
                                  : colors.statusError,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: metrics.sp16),
              Text(
                'Registered models',
                style: typo.micro.copyWith(color: colors.textMuted),
              ),
              SizedBox(height: metrics.sp4),
              Text(
                '$modelCount',
                style: typo.heading.copyWith(color: colors.textPrimary),
              ),
              SizedBox(height: metrics.sp4),
              Text(
                'Local Ollama runs free on your Mac; cloud providers bill '
                'per token through their own dashboards.',
                style: typo.small.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
        ),
        SizedBox(height: metrics.sp16),
        // Wrap (not Row): inside the shell's canvas pane the detail column
        // can be ~300px wide at the 1200px minimum window; the button then
        // drops below the caption instead of overflowing by a few pixels.
        Wrap(
          spacing: metrics.sp8,
          runSpacing: metrics.sp8,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Text(
              'Choose where your models come from.',
              style: typo.small.copyWith(color: colors.textSecondary),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            WafaButton(
              variant: WafaButtonVariant.primary,
              compact: true,
              icon: LucideIcons.plus,
              label: 'Add AI Provider',
              semanticLabel: 'Add AI Provider',
              onPressed: state.isBusy ? null : _openAddProvider,
            ),
          ],
        ),
        SizedBox(height: metrics.sp16),
        if (state.models.isEmpty)
          Container(
            padding: EdgeInsets.all(metrics.sp16),
            decoration: BoxDecoration(
              color: colors.bgSurface,
              borderRadius: BorderRadius.circular(metrics.radiusMedium),
              border: Border.all(color: colors.borderSubtle),
            ),
            child: Text(
              state.isLoading
                  ? 'Loading connected providers…'
                  : 'No providers connected yet. Add one to get started.',
              style: typo.small.copyWith(color: colors.textMuted),
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: colors.bgSurface,
              borderRadius: BorderRadius.circular(metrics.radiusMedium),
              border: Border.all(color: colors.borderSubtle),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < groups.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: metrics.borderWidth,
                      thickness: metrics.borderWidth,
                      color: colors.borderSubtle,
                      indent: metrics.sp12,
                      endIndent: metrics.sp12,
                    ),
                  _ProviderRow(
                    group: groups[i],
                    busy: state.isBusy,
                    expanded: _expanded.contains(groups[i].id),
                    testing:
                        state.testingModelId != null &&
                        groups[i].models.any(
                          (m) => m.id == state.testingModelId,
                        ),
                    onToggle: () => _toggleExpanded(groups[i].id),
                    onOpen: () => showProviderModelsExplorerDialog(
                      context,
                      initialProviderId: groups[i].id,
                    ),
                    onTest: () {
                      final first = groups[i].firstModel;
                      if (first != null) {
                        ref
                            .read(modelRouterControllerProvider.notifier)
                            .testModel(first.id);
                      }
                    },
                    onAddModels: _openAddProvider,
                    onRemove:
                        groups[i].models.any(
                          (m) =>
                              !m.isLocalOllama && m.id != kLocalOllamaModelId,
                        )
                        ? () => _confirmRemoveProvider(context, groups[i])
                        : null,
                  ),
                ],
              ],
            ),
          ),
        SizedBox(height: metrics.sp12),
        Text(
          '${groups.length} connected provider${groups.length == 1 ? '' : 's'}'
          ' · ${state.models.length} models'
          '${state.isLoading ? ' · syncing' : ''}',
          style: typo.micro.copyWith(color: colors.textMuted),
        ),
      ],
    );
  }
}

/// One connected-provider row (Kilo-style): initialled avatar, name +
/// type subtitle, model count, remove icon, expand chevron. Expansion
/// reveals quick actions (test / add models / open explorer).
class _ProviderRow extends StatelessWidget {
  const _ProviderRow({
    required this.group,
    required this.busy,
    required this.expanded,
    required this.testing,
    required this.onToggle,
    required this.onOpen,
    required this.onTest,
    required this.onAddModels,
    this.onRemove,
  });

  final ProviderGroup group;
  final bool busy;
  final bool expanded;
  final bool testing;
  final VoidCallback onToggle;
  final VoidCallback onOpen;
  final VoidCallback onTest;
  final VoidCallback onAddModels;
  final VoidCallback? onRemove;

  String get _initials {
    final name = group.name.trim();
    if (name.isEmpty) return '?';
    final words = name
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.length == 1) {
      final word = words.first;
      return word.length >= 2
          ? word.substring(0, 2).toUpperCase()
          : word.toUpperCase();
    }
    return '${words.first[0]}${words[1][0]}'.toUpperCase();
  }

  String get _subtitle {
    final type = group.type.trim();
    if (type.isEmpty) return 'Custom';
    return switch (type.toLowerCase()) {
      'openai-compatible' => 'Custom',
      'google' => 'Google',
      'ollama' => 'Local',
      _ => type,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: metrics.sp12,
            vertical: metrics.sp8,
          ),
          child: Row(
            children: [
              Container(
                width: metrics.sp32,
                height: metrics.sp32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.bgElevated,
                  borderRadius: BorderRadius.circular(metrics.radiusSmall),
                  border: Border.all(color: colors.borderSubtle),
                ),
                child: Text(
                  _initials,
                  style: typo.micro.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              SizedBox(width: metrics.sp12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.name,
                      style: typo.small.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '$_subtitle · ${group.modelCount} model'
                      '${group.modelCount == 1 ? '' : 's'}',
                      style: typo.micro,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (onRemove != null)
                WafaButton(
                  variant: WafaButtonVariant.icon,
                  compact: true,
                  icon: LucideIcons.trash2,
                  tooltip: 'Remove ${group.name}',
                  semanticLabel: 'Remove ${group.name} provider',
                  foregroundOverride: colors.textMuted,
                  onPressed: busy ? null : onRemove,
                ),
              Semantics(
                button: true,
                label: expanded
                    ? 'Collapse ${group.name}'
                    : 'Expand ${group.name}',
                child: Tooltip(
                  message: expanded
                      ? 'Collapse ${group.name}'
                      : 'Expand ${group.name}',
                  child: InkWell(
                    onTap: busy ? null : onToggle,
                    borderRadius: BorderRadius.circular(metrics.radiusSmall),
                    child: Padding(
                      padding: EdgeInsets.all(metrics.sp4),
                      child: Icon(
                        expanded
                            ? LucideIcons.chevronUp
                            : LucideIcons.chevronDown,
                        size: metrics.iconSm,
                        color: colors.textMuted,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (expanded)
          Padding(
            padding: EdgeInsets.only(
              left: metrics.sp12,
              right: metrics.sp12,
              bottom: metrics.sp12,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (group.baseURL.isNotEmpty)
                  Text(
                    group.baseURL,
                    style: typo.codeSmall.copyWith(color: colors.textMuted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                SizedBox(height: metrics.sp8),
                Wrap(
                  spacing: metrics.sp8,
                  runSpacing: metrics.sp8,
                  children: [
                    WafaButton(
                      variant: WafaButtonVariant.secondary,
                      compact: true,
                      icon: LucideIcons.sparkles,
                      label: 'Browse Models',
                      semanticLabel: 'Browse ${group.name} models',
                      onPressed: busy ? null : onOpen,
                    ),
                    WafaButton(
                      variant: WafaButtonVariant.secondary,
                      compact: true,
                      icon: LucideIcons.plug,
                      label: testing ? 'Testing…' : 'Test Connection',
                      semanticLabel: 'Test connection for ${group.name}',
                      onPressed: busy || testing ? null : onTest,
                    ),
                    WafaButton(
                      variant: WafaButtonVariant.ghost,
                      compact: true,
                      icon: LucideIcons.plus,
                      label: 'Add More Models',
                      semanticLabel: 'Add more models to ${group.name}',
                      onPressed: busy ? null : onAddModels,
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}
