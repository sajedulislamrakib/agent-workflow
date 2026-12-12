import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../engine/application/model_router_controller.dart';
import '../../engine/domain/agent_role.dart';
import '../../engine/domain/provider_grouping.dart';

/// "Specialist Agent Roles" settings pane: per-role model pins, reasoning
/// effort, and reset-to-auto (`GET`/`PUT`/`DELETE /api/agents/roles`).
class SettingsRolesSection extends ConsumerWidget {
  const SettingsRolesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final state = ref.watch(modelRouterControllerProvider);
    final notifier = ref.read(modelRouterControllerProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Agent roles',
                style: typo.sectionLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              state.isLoading ? 'Syncing…' : '${state.roles.length} roles',
              style: typo.micro.copyWith(color: colors.textMuted),
            ),
            SizedBox(width: metrics.sp8),
            WafaButton(
              variant: WafaButtonVariant.secondary,
              compact: true,
              icon: LucideIcons.rotateCcw,
              label: state.isBusy ? 'Resetting…' : 'Reset All Roles',
              onPressed: state.isBusy ? null : notifier.resetAgentRoles,
            ),
          ],
        ),
        SizedBox(height: metrics.sp8),
        Container(
          padding: EdgeInsets.all(metrics.sp12),
          decoration: BoxDecoration(
            color: colors.bgSurface,
            borderRadius: BorderRadius.circular(metrics.radiusSmall),
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final assignment in state.roles)
                _RoleRow(
                  assignment: assignment,
                  models: state.models,
                  onModelChanged: (modelId) => notifier.updateRole(
                    assignment.role,
                    modelId: modelId,
                    reasoningEffort: assignment.reasoningEffort,
                  ),
                  onEffortChanged: (effort) => notifier.updateRole(
                    assignment.role,
                    modelId: assignment.pinnedModelId,
                    reasoningEffort: effort,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RoleRow extends StatelessWidget {
  const _RoleRow({
    required this.assignment,
    required this.models,
    required this.onModelChanged,
    required this.onEffortChanged,
  });

  final AgentRoleAssignment assignment;
  final List<RouterModel> models;
  final ValueChanged<String?> onModelChanged;
  final ValueChanged<ReasoningEffort> onEffortChanged;

  String get _selectedLabel {
    final pinnedId = assignment.pinnedModelId;
    if (pinnedId == null || pinnedId.isEmpty) {
      return 'Auto (smart routing)';
    }
    for (final model in models) {
      if (model.id == pinnedId) return model.displayLabel;
    }
    return pinnedId;
  }

  Future<void> _openModelPicker(BuildContext context) async {
    final picked = await showDialog<String?>(
      context: context,
      builder: (_) => _RoleModelPickerDialog(
        roleLabel: assignment.role.label,
        roleTitle: assignment.role.label,
        models: models,
        selectedModelId: assignment.pinnedModelId,
      ),
    );
    // Dialog pops with the sentinel for Auto, a model id, or null on cancel.
    if (picked == _RoleModelPickerDialog.autoSentinel) {
      onModelChanged(null);
    } else if (picked != null) {
      onModelChanged(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: metrics.sp4 + metrics.sp4 / 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      assignment.role.label,
                      style: typo.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(assignment.title, style: typo.micro),
                  ],
                ),
              ),
              SizedBox(width: metrics.sp8),
              Semantics(
                button: true,
                label: 'Model for ${assignment.role.label}: $_selectedLabel',
                child: Tooltip(
                  message: 'Search and select model',
                  child: InkWell(
                    key: Key('role-model-picker-${assignment.role.id}'),
                    onTap: () => _openModelPicker(context),
                    borderRadius: BorderRadius.circular(metrics.radiusSmall),
                    child: Container(
                      width: metrics.sp32 * 5,
                      height: metrics.controlHeight,
                      padding:
                          EdgeInsets.symmetric(horizontal: metrics.sp8),
                      decoration: BoxDecoration(
                        color: colors.bgElevated,
                        borderRadius:
                            BorderRadius.circular(metrics.radiusSmall),
                        border: Border.all(color: colors.borderSubtle),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _selectedLabel,
                              style: typo.micro
                                  .copyWith(color: colors.textPrimary),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          SizedBox(width: metrics.sp4),
                          Icon(
                            LucideIcons.chevronDown,
                            size: metrics.iconSm,
                            color: colors.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: metrics.sp4 + metrics.sp4 / 2),
          Wrap(
            spacing: metrics.sp4,
            children: [
              for (final effort in ReasoningEffort.values)
                WafaChip(
                  label: effort.label,
                  tone: assignment.reasoningEffort == effort
                      ? WafaChipTone.sky
                      : WafaChipTone.neutral,
                  onTap: () => onEffortChanged(effort),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Searchable model picker for a specialist role — mirrors the title-bar
/// selector (`WafaSearchField` + `modelMatchesSearch`) so long model lists
/// stay findable. Pops with [autoSentinel] for Auto, a model id, or null
/// when dismissed.
class _RoleModelPickerDialog extends StatefulWidget {
  const _RoleModelPickerDialog({
    required this.roleLabel,
    required this.roleTitle,
    required this.models,
    required this.selectedModelId,
  });

  static const String autoSentinel = '__auto__';

  final String roleLabel;
  final String roleTitle;
  final List<RouterModel> models;
  final String? selectedModelId;

  @override
  State<_RoleModelPickerDialog> createState() => _RoleModelPickerDialogState();
}

/// Flat lazy-list entries for the picker (group header / model / spacer),
/// mirroring the title-bar selector so 400+ model catalogs stay cheap.
sealed class _PickerEntry {
  const _PickerEntry();
}

class _PickerSpacer extends _PickerEntry {
  const _PickerSpacer(this.height);
  final double height;
}

class _PickerGroupHeader extends _PickerEntry {
  const _PickerGroupHeader(this.group, this.visibleCount);
  final ProviderGroup group;
  final int visibleCount;
}

class _PickerModel extends _PickerEntry {
  const _PickerModel(this.model);
  final RouterModel model;
}

class _RoleModelPickerDialogState extends State<_RoleModelPickerDialog> {
  final TextEditingController _search = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  String _query = '';

  /// Provider filter chip selection; `null` means "All providers".
  String? _providerFilter;
  final Set<String> _collapsedGroups = {};

  List<ProviderGroup> get _groups => groupModelsByProvider(widget.models);

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  bool _matchesAuto() {
    if (_providerFilter != null) return false;
    if (_query.trim().isEmpty) return true;
    final tokens = _query
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty);
    const haystacks = ['auto', 'smart routing', 'auto smart routing'];
    return tokens.every(
      (token) => haystacks.any((h) => h.contains(token)),
    );
  }

  void _pick(String? modelId) =>
      Navigator.of(context).pop(modelId ?? _RoleModelPickerDialog.autoSentinel);

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    final groups = _groups.where(
      (g) => _providerFilter == null || g.id == _providerFilter,
    );

    // Flat entry list: group header (collapsible, with match count) then
    // its filtered models. Groups with zero matches are hidden entirely.
    final entries = <_PickerEntry>[];
    var totalVisible = 0;
    for (final group in groups) {
      final visible = [
        for (final m in group.models)
          if (modelMatchesSearch(m, _query)) m,
      ];
      if (visible.isEmpty) continue;
      totalVisible += visible.length;
      if (entries.isNotEmpty) entries.add(_PickerSpacer(metrics.sp12));
      entries.add(_PickerGroupHeader(group, visible.length));
      if (!_collapsedGroups.contains(group.id)) {
        for (final m in visible) {
          entries.add(_PickerModel(m));
        }
      }
    }

    final showAuto = _matchesAuto();
    final isAutoSelected =
        widget.selectedModelId == null || widget.selectedModelId!.isEmpty;

    return WafaModalShell(
      icon: LucideIcons.sparkles,
      title: 'Select model for ${widget.roleLabel}',
      subtitle: '${widget.roleTitle} · '
          '${widget.models.length} models available',
      width: 520,
      child: Focus(
        autofocus: true,
        onKeyEvent: (node, event) {
          if (event is KeyDownEvent &&
              event.logicalKey == LogicalKeyboardKey.escape) {
            Navigator.of(context).pop();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WafaSearchField(
              controller: _search,
              focusNode: _searchFocus,
              placeholder: 'Search models, ids, providers…',
              semanticLabel: 'Search models',
              onChanged: (value) => setState(() => _query = value),
            ),
            if (_groups.length > 1) ...[
              SizedBox(height: metrics.sp8),
              Wrap(
                spacing: metrics.sp4,
                runSpacing: metrics.sp4,
                children: [
                  WafaChip(
                    label: 'All providers',
                    tone: _providerFilter == null
                        ? WafaChipTone.sky
                        : WafaChipTone.neutral,
                    onTap: () => setState(() => _providerFilter = null),
                  ),
                  for (final group in _groups)
                    WafaChip(
                      label: '${group.name} (${group.modelCount})',
                      tone: _providerFilter == group.id
                          ? WafaChipTone.sky
                          : WafaChipTone.neutral,
                      onTap: () => setState(
                        () => _providerFilter = _providerFilter == group.id
                            ? null
                            : group.id,
                      ),
                    ),
                ],
              ),
            ],
            SizedBox(height: metrics.sp12),
            if (showAuto)
              _PickerOptionRow(
                label: 'Auto (smart routing)',
                subtitle: 'Complexity-based model routing',
                selected: isAutoSelected,
                onTap: () => _pick(null),
              ),
            if (widget.models.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: metrics.sp16),
                child: Text(
                  _query.isEmpty
                      ? 'No models registered yet.'
                      : 'No models match "$_query".',
                  style: typo.small.copyWith(color: colors.textMuted),
                ),
              )
            else if (!showAuto && totalVisible == 0)
              Padding(
                padding: EdgeInsets.symmetric(vertical: metrics.sp16),
                child: Text(
                  _providerFilter != null
                      ? 'No models match "$_query" in this provider.'
                      : 'No models match "$_query".',
                  style: typo.small.copyWith(color: colors.textMuted),
                ),
              )
            else
              SizedBox(
                height: ((_providerFilter == null && _groups.length > 1)
                        ? (MediaQuery.sizeOf(context).height * 0.82) - 300
                        : (MediaQuery.sizeOf(context).height * 0.82) - 260)
                    .clamp(160.0, 420.0),
                child: ListView.builder(
                  padding: EdgeInsets.zero,
                  itemCount: entries.length,
                  itemBuilder: (context, index) {
                    return switch (entries[index]) {
                      _PickerSpacer(:final height) => SizedBox(height: height),
                      _PickerGroupHeader(:final group, :final visibleCount) =>
                        _PickerGroupHeaderRow(
                          group: group,
                          visibleCount: visibleCount,
                          collapsed: _collapsedGroups.contains(group.id),
                          onToggle: () => setState(() {
                            if (!_collapsedGroups.add(group.id)) {
                              _collapsedGroups.remove(group.id);
                            }
                          }),
                        ),
                      _PickerModel(:final model) => Padding(
                          padding: EdgeInsets.only(bottom: metrics.sp4),
                          child: _PickerOptionRow(
                            label: model.displayLabel,
                            subtitle: model.modelName == model.id
                                ? model.id
                                : '${model.modelName} · ${model.id}',
                            tier: model.tier,
                            selected: widget.selectedModelId == model.id,
                            onTap: () => _pick(model.id),
                          ),
                        ),
                    };
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Collapsible provider group header inside the picker list
/// (mirrors the title-bar selector's `_GroupHeader`).
class _PickerGroupHeaderRow extends StatelessWidget {
  const _PickerGroupHeaderRow({
    required this.group,
    required this.visibleCount,
    required this.collapsed,
    required this.onToggle,
  });

  final ProviderGroup group;
  final int visibleCount;
  final bool collapsed;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Semantics(
      button: true,
      label:
          '${collapsed ? 'Expand' : 'Collapse'} ${group.name}, '
          '$visibleCount models',
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(metrics.radiusSmall),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: metrics.sp8,
            vertical: metrics.sp4,
          ),
          child: Row(
            children: [
              Icon(
                collapsed ? LucideIcons.chevronRight : LucideIcons.chevronDown,
                size: metrics.iconSm,
                color: colors.textMuted,
              ),
              SizedBox(width: metrics.sp4),
              Expanded(
                child: Text(
                  group.name.toUpperCase(),
                  style: typo.sectionLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '$visibleCount',
                style: typo.micro.copyWith(color: colors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerOptionRow extends StatefulWidget {
  const _PickerOptionRow({
    required this.label,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.tier,
  });

  final String label;
  final String? subtitle;
  final String? tier;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_PickerOptionRow> createState() => _PickerOptionRowState();
}

class _PickerOptionRowState extends State<_PickerOptionRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    final bg = widget.selected
        ? colors.bgSelected
        : _hovered
        ? colors.bgHover
        : Colors.transparent;
    final hasTier = widget.tier != null && widget.tier!.isNotEmpty;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Semantics(
        button: true,
        label: widget.label,
        selected: widget.selected,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(metrics.radiusSmall),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: metrics.sp8,
              vertical: metrics.sp4 + metrics.sp4 / 2,
            ),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(metrics.radiusSmall),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.label,
                        style: typo.small.copyWith(
                          color: widget.selected || _hovered
                              ? colors.textPrimary
                              : colors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (widget.subtitle != null &&
                          widget.subtitle!.isNotEmpty &&
                          widget.subtitle != widget.label)
                        Text(
                          widget.subtitle!,
                          style: typo.micro,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                if (hasTier) ...[
                  WafaChip(label: widget.tier!, tone: WafaChipTone.neutral),
                  SizedBox(width: metrics.sp8),
                ],
                if (widget.selected)
                  Icon(
                    LucideIcons.check,
                    size: metrics.iconSm,
                    color: colors.accentSky,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
