import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../features/engine/domain/agent_role.dart';
import '../../features/engine/domain/provider_grouping.dart';
import '../theme/wafa_theme.dart';
import 'wafa_button.dart';
import 'wafa_chip.dart';
import 'wafa_search_field.dart';

/// Shared searchable model selector menu (title-bar popover + composer
/// picker). Pure props — no feature controllers — so both surfaces stay
/// in sync (grouping, favorites, search) from one implementation.
///
/// Renders: optional provider rail (composer/Kilo variant), search field,
/// Auto row, ★ Favorites section, collapsible provider groups, and an
/// optional effort footer. Selection/star callbacks are owned by callers.
class ModelSelectorMenu extends StatefulWidget {
  const ModelSelectorMenu({
    super.key,
    required this.models,
    required this.activeModelId,
    required this.favoriteModelIds,
    required this.onToggleFavorite,
    required this.onSelectModel,
    this.showProviderRail = false,
    this.effortLabel,
    this.onSelectEffort,
    this.effortOptions = const [],
    this.footer,
    this.width,
  });

  final List<RouterModel> models;
  final String? activeModelId;
  final Set<String> favoriteModelIds;
  final ValueChanged<String> onToggleFavorite;

  /// `null` selects Auto Smart Routing.
  final ValueChanged<String?> onSelectModel;

  /// Kilo composer variant: left rail with ★ + one entry per provider.
  final bool showProviderRail;

  /// Effort footer (composer variant): current label + selectable options.
  /// When [onSelectEffort] is null the footer is hidden.
  final String? effortLabel;
  final ValueChanged<String>? onSelectEffort;
  final List<String> effortOptions;

  /// Extra section rendered below the list (title-bar stack picker).
  final Widget? footer;

  final double? width;

  @override
  State<ModelSelectorMenu> createState() => _ModelSelectorMenuState();
}

class _ModelSelectorMenuState extends State<ModelSelectorMenu> {
  final TextEditingController _search = TextEditingController();
  String _query = '';
  final Set<String> _collapsedGroups = {};
  String? _railFilter;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _isFavorite(RouterModel model) =>
      model.isFavorite || widget.favoriteModelIds.contains(model.id);

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    final groups = groupModelsByProvider(widget.models);
    final favorites = [
      for (final m in widget.models)
        if (_isFavorite(m) && modelMatchesSearch(m, _query)) m,
    ];

    String? groupIdOf(RouterModel m) =>
        groups.where((g) => g.models.contains(m)).firstOrNull?.id;

    List<_MenuEntry> groupEntries() {
      final entries = <_MenuEntry>[];
      for (final group in groups) {
        if (_railFilter != null && group.id != _railFilter) continue;
        final visible = group.models
            .where((m) => modelMatchesSearch(m, _query))
            .toList(growable: false);
        if (visible.isEmpty) continue;
        entries.add(_SpacerEntry(metrics.sp12));
        entries.add(_GroupEntry(group, visible.length));
        if (!_collapsedGroups.contains(group.id)) {
          for (final m in visible) {
            entries.add(_ModelEntry(m));
          }
        }
      }
      return entries;
    }

    final entries = <_MenuEntry>[
      if (favorites.isNotEmpty &&
          (_railFilter == null ||
              favorites.any((m) => groupIdOf(m) == _railFilter))) ...[
        _SpacerEntry(metrics.sp12),
        const _FavHeaderEntry(),
        _SpacerEntry(metrics.sp8),
        for (final m in favorites)
          if (_railFilter == null || groupIdOf(m) == _railFilter)
            _ModelEntry(m),
      ],
      if (widget.models.isEmpty)
        const _EmptyEntry()
      else
        ...groupEntries(),
    ];

    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WafaSearchField(
          controller: _search,
          placeholder: 'Search models or providers…',
          semanticLabel: 'Search models',
          onChanged: (value) => setState(() => _query = value),
        ),
        SizedBox(height: metrics.sp8),
        _ModelOptionRow(
          label: 'Auto Smart Routing',
          subtitle: 'Complexity-based model routing',
          selected:
              widget.activeModelId == null || widget.activeModelId!.isEmpty,
          isFavorite: false,
          onToggleFavorite: null,
          onTap: () => widget.onSelectModel(null),
        ),
        Flexible(
          child: ListView.builder(
            padding: EdgeInsets.zero,
            itemCount: entries.length,
            itemBuilder: (context, index) {
              return switch (entries[index]) {
                _SpacerEntry(:final height) => SizedBox(height: height),
                _FavHeaderEntry() => Padding(
                  padding: EdgeInsets.symmetric(horizontal: metrics.sp8),
                  child: Text(
                    '★ FAVORITES / STARRED',
                    style: typo.sectionLabel,
                  ),
                ),
                _EmptyEntry() => Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: metrics.sp8,
                    vertical: metrics.sp12,
                  ),
                  child: Text('No models registered', style: typo.micro),
                ),
                _GroupEntry(:final group, :final count) => _GroupHeader(
                  name: group.name,
                  count: count,
                  collapsed: _collapsedGroups.contains(group.id),
                  onToggle: () => setState(() {
                    if (!_collapsedGroups.add(group.id)) {
                      _collapsedGroups.remove(group.id);
                    }
                  }),
                ),
                _ModelEntry(:final model) => _ModelOptionRow(
                  label: model.displayLabel,
                  subtitle: model.modelName,
                  tier: model.tier,
                  selected: widget.activeModelId == model.id,
                  isFavorite: _isFavorite(model),
                  onToggleFavorite: () => widget.onToggleFavorite(model.id),
                  onTap: () => widget.onSelectModel(model.id),
                ),
              };
            },
          ),
        ),
        if (widget.onSelectEffort != null) ...[
          Padding(
            padding: EdgeInsets.symmetric(vertical: metrics.sp8),
            child: Divider(
              height: metrics.borderWidth,
              thickness: metrics.borderWidth,
              color: colors.borderSubtle,
            ),
          ),
          Row(
            children: [
              Text('Effort', style: typo.small),
              const Spacer(),
              for (final option in widget.effortOptions) ...[
                WafaChip(
                  label: option,
                  tone: option == widget.effortLabel
                      ? WafaChipTone.sky
                      : WafaChipTone.neutral,
                  onTap: () => widget.onSelectEffort!(option),
                ),
                SizedBox(width: metrics.sp4),
              ],
            ],
          ),
        ],
        ?widget.footer,
      ],
    );

    return Material(
      color: Colors.transparent,
      child: Container(
        width: widget.width ?? (metrics.sp32 * 10 + metrics.sp16),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.72,
        ),
        padding: EdgeInsets.all(metrics.sp12),
        decoration: BoxDecoration(
          color: colors.bgElevated,
          borderRadius: BorderRadius.circular(metrics.radiusMedium),
          border: Border.all(color: colors.borderStrong),
          boxShadow: metrics.overlayShadow,
        ),
        child: widget.showProviderRail
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ProviderRail(
                    groups: groups,
                    selectedId: _railFilter,
                    favoritesActive: _railFilter == null,
                    onSelect: (id) => setState(() => _railFilter = id),
                  ),
                  SizedBox(width: metrics.sp12),
                  VerticalDivider(
                    width: metrics.borderWidth,
                    thickness: metrics.borderWidth,
                    color: colors.borderSubtle,
                  ),
                  SizedBox(width: metrics.sp12),
                  Expanded(child: body),
                ],
              )
            : body,
      ),
    );
  }
}

/// Left rail (Kilo variant): ★ favorites + one avatar per provider group.
class _ProviderRail extends StatelessWidget {
  const _ProviderRail({
    required this.groups,
    required this.selectedId,
    required this.favoritesActive,
    required this.onSelect,
  });

  final List<ProviderGroup> groups;
  final String? selectedId;
  final bool favoritesActive;
  final ValueChanged<String?> onSelect;

  String _initials(String name) {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return '?';
    if (words.length == 1) {
      final w = words.first;
      return (w.length >= 2 ? w.substring(0, 2) : w).toUpperCase();
    }
    return '${words.first[0]}${words[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    Widget tile({
      required String label,
      required String tooltip,
      required bool selected,
      required VoidCallback onTap,
      Widget? child,
    }) {
      return Tooltip(
        message: tooltip,
        child: Semantics(
          button: true,
          label: tooltip,
          selected: selected,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(metrics.radiusSmall),
            child: Container(
              width: metrics.sp32,
              height: metrics.sp32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? colors.bgSelected : colors.bgHover,
                borderRadius: BorderRadius.circular(metrics.radiusSmall),
                border: Border.all(
                  color: selected ? colors.borderStrong : colors.borderSubtle,
                ),
              ),
              child:
                  child ??
                  Text(
                    label,
                    style: typo.micro.copyWith(
                      color: colors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width: metrics.sp32,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          tile(
            label: '★',
            tooltip: 'All providers & favorites',
            selected: favoritesActive,
            onTap: () => onSelect(null),
            child: Icon(
              LucideIcons.star,
              size: metrics.iconSm,
              color: favoritesActive
                  ? colors.accentAmber
                  : colors.textMuted,
            ),
          ),
          SizedBox(height: metrics.sp8),
          for (final group in groups) ...[
            tile(
              label: _initials(group.name),
              tooltip: '${group.name} (${group.modelCount})',
              selected: selectedId == group.id,
              onTap: () => onSelect(selectedId == group.id ? null : group.id),
            ),
            SizedBox(height: metrics.sp8),
          ],
        ],
      ),
    );
  }
}

/// Flat lazy-list entry for the selector menu.
sealed class _MenuEntry {
  const _MenuEntry();
}

class _SpacerEntry extends _MenuEntry {
  const _SpacerEntry(this.height);
  final double height;
}

class _FavHeaderEntry extends _MenuEntry {
  const _FavHeaderEntry();
}

class _EmptyEntry extends _MenuEntry {
  const _EmptyEntry();
}

class _GroupEntry extends _MenuEntry {
  const _GroupEntry(this.group, this.count);
  final ProviderGroup group;
  final int count;
}

class _ModelEntry extends _MenuEntry {
  const _ModelEntry(this.model);
  final RouterModel model;
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({
    required this.name,
    required this.count,
    required this.collapsed,
    required this.onToggle,
  });

  final String name;
  final int count;
  final bool collapsed;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Semantics(
      button: true,
      label: collapsed ? 'Expand $name' : 'Collapse $name',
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
                size: metrics.sp12,
                color: colors.textMuted,
              ),
              SizedBox(width: metrics.sp4),
              Expanded(
                child: Text(
                  name.toUpperCase(),
                  style: typo.sectionLabel.copyWith(color: colors.textMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '$count',
                style: typo.micro.copyWith(color: colors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModelOptionRow extends StatefulWidget {
  const _ModelOptionRow({
    required this.label,
    required this.selected,
    required this.isFavorite,
    required this.onTap,
    this.subtitle,
    this.tier,
    this.onToggleFavorite,
  });

  final String label;
  final String? subtitle;
  final String? tier;
  final bool selected;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback? onToggleFavorite;

  @override
  State<_ModelOptionRow> createState() => _ModelOptionRowState();
}

class _ModelOptionRowState extends State<_ModelOptionRow> {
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
      child: GestureDetector(
        onTap: widget.onTap,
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
              if (widget.onToggleFavorite != null)
                WafaButton(
                  variant: WafaButtonVariant.icon,
                  compact: true,
                  icon: LucideIcons.star,
                  tooltip: widget.isFavorite
                      ? 'Remove from favorites'
                      : 'Add to favorites',
                  semanticLabel: widget.isFavorite
                      ? 'Unstar ${widget.label}'
                      : 'Star ${widget.label}',
                  foregroundOverride: widget.isFavorite
                      ? colors.accentAmber
                      : colors.textMuted,
                  onPressed: widget.onToggleFavorite,
                )
              else
                SizedBox(width: metrics.iconSm + metrics.sp8),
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
    );
  }
}
