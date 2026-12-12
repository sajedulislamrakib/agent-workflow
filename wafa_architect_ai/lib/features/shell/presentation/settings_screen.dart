import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/layout_limits.dart';
import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../mcp/presentation/budget_guard_section.dart';
import '../../mcp/presentation/mcp_servers_section.dart';
import '../../productivity/presentation/google_workspace_settings_section.dart';
import '../../settings_tools/presentation/flutter_tools_section.dart';
import '../../settings_tools/presentation/project_rules_section.dart';
import '../../settings_tools/presentation/telemetry_section.dart';
import 'settings_general_section.dart';
import 'settings_models_section.dart';
import 'settings_roles_section.dart';

/// Settings groups, mirroring the Kilo-style two-column layout:
/// a slim grouped sidebar on the left, a breadcrumb detail pane on the right.
enum SettingsGroup {
  general('General'),
  ai('AI'),
  tools('Tools');

  const SettingsGroup(this.label);
  final String label;
}

/// The eight dedicated Settings categories (spec §20), in plain language.
enum SettingsCategory {
  general(
    'General',
    'Endpoint, appearance, and editor preferences',
    LucideIcons.settings,
    SettingsGroup.general,
  ),
  models(
    'AI Providers',
    'Where your models come from — keys, discovery, and testing',
    LucideIcons.cpu,
    SettingsGroup.ai,
  ),
  roles(
    'Agent Roles',
    'Which model each specialist role uses, and how hard it thinks',
    LucideIcons.users,
    SettingsGroup.ai,
  ),
  mcp(
    'MCP Servers',
    'Tools the agent can call — local and remote servers',
    LucideIcons.graphHub,
    SettingsGroup.ai,
  ),
  budget(
    'Budget Guard',
    'Daily and monthly spending limits with automatic fallback',
    LucideIcons.piggyBank,
    SettingsGroup.ai,
  ),
  rules(
    'Project Rules',
    'Your project handbook (WAFA.md) and codebase memory',
    LucideIcons.fileText,
    SettingsGroup.tools,
  ),
  flutter(
    'Flutter Tools',
    'DevTools connection, app audit, and release prep',
    LucideIcons.smartphone,
    SettingsGroup.tools,
  ),
  telemetry(
    'Usage & Cost',
    'Token usage, spending breakdown, and recent calls',
    LucideIcons.activity,
    SettingsGroup.tools,
  ),
  googleWorkspace(
    'Google Workspace',
    'Gmail, Calendar and Drive connection and permissions',
    LucideIcons.mail,
    SettingsGroup.general,
  );

  const SettingsCategory(this.label, this.description, this.icon, this.group);

  final String label;
  final String description;
  final IconData icon;
  final SettingsGroup group;
}

/// Dedicated full-workspace Settings screen (Kilo-style), presented as a
/// centered modal panel over a scrim: searchable grouped sidebar +
/// breadcrumb detail pane. Owns its own scrim so any host (shell overlay,
/// Navigator route) gets the reference look without extra wiring.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.onClose,
    this.initialCategory = SettingsCategory.general,
  });

  final VoidCallback onClose;
  final SettingsCategory initialCategory;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late SettingsCategory _category = widget.initialCategory;
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Widget _detailFor(SettingsCategory category) {
    return switch (category) {
      SettingsCategory.general => const SettingsGeneralSection(),
      SettingsCategory.models => const SettingsModelsSection(),
      SettingsCategory.roles => const SettingsRolesSection(),
      SettingsCategory.mcp => const McpServersSection(),
      SettingsCategory.budget => const BudgetGuardSection(),
      SettingsCategory.rules => const ProjectRulesSection(),
      SettingsCategory.flutter => const FlutterToolsSection(),
      SettingsCategory.telemetry => const TelemetrySection(),
      SettingsCategory.googleWorkspace =>
        const GoogleWorkspaceSettingsSection(),
    };
  }

  List<SettingsCategory> _visibleCategories() {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return SettingsCategory.values;
    return SettingsCategory.values
        .where(
          (c) =>
              c.label.toLowerCase().contains(q) ||
              c.description.toLowerCase().contains(q),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    return Stack(
      children: [
        // Scrim: dims the app behind the panel; tap outside closes.
        Positioned.fill(
          child: GestureDetector(
            onTap: widget.onClose,
            child: ColoredBox(
              color: colors.textPrimary.withValues(alpha: 0.28),
            ),
          ),
        ),
        Center(
          child: Padding(
            padding: EdgeInsets.all(metrics.sp24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100, maxHeight: 820),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(metrics.radiusLarge * 1.5),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.bgBase,
                    border: Border.all(color: colors.borderSubtle),
                    boxShadow: [
                      BoxShadow(
                        color: colors.textPrimary.withValues(alpha: 0.18),
                        blurRadius: 32,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: _buildPanel(context),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPanel(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final visible = _visibleCategories();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Sidebar ────────────────────────────────────────────────────
        SizedBox(
          key: const Key('settings-sidebar'),
          width: LayoutLimits.settingsSidebarWidth,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.bgSurface,
              border: Border(right: BorderSide(color: colors.borderSubtle)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    metrics.sp12,
                    metrics.sp12,
                    metrics.sp12,
                    metrics.sp8,
                  ),
                  child: WafaSearchField(
                    controller: _searchController,
                    placeholder: 'Search settings',
                    semanticLabel: 'Search settings',
                    onChanged: (value) => setState(() => _query = value),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      metrics.sp8,
                      metrics.sp4,
                      metrics.sp8,
                      metrics.sp12,
                    ),
                    children: [
                      for (final group in SettingsGroup.values) ...[
                        if (visible.any((c) => c.group == group)) ...[
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              metrics.sp12,
                              metrics.sp12,
                              metrics.sp12,
                              metrics.sp4,
                            ),
                            child: Text(
                              group.label,
                              style: typo.sectionLabel.copyWith(
                                color: colors.textMuted,
                              ),
                            ),
                          ),
                          for (final category in visible.where(
                            (c) => c.group == group,
                          ))
                            _CategoryRow(
                              category: category,
                              selected: category == _category,
                              onTap: () => setState(() => _category = category),
                            ),
                        ],
                      ],
                      if (visible.isEmpty)
                        Padding(
                          padding: EdgeInsets.all(metrics.sp16),
                          child: Text(
                            'No settings match “$_query”.',
                            style: typo.small.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(metrics.sp12),
                  child: Text(
                    '⌘, Settings · Esc to close',
                    style: typo.micro.copyWith(color: colors.textMuted),
                  ),
                ),
              ],
            ),
          ),
        ),
        // ── Detail pane ────────────────────────────────────────────────
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: metrics.sp24,
                  vertical: metrics.sp16,
                ),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: colors.borderSubtle),
                  ),
                ),
                child: Row(
                  children: [
                    Text(
                      'Settings',
                      style: typo.body.copyWith(color: colors.textMuted),
                    ),
                    SizedBox(width: metrics.sp8),
                    Icon(
                      LucideIcons.chevronRight,
                      size: metrics.iconSm,
                      color: colors.textMuted,
                    ),
                    SizedBox(width: metrics.sp8),
                    Expanded(
                      child: Text(
                        _category.label,
                        style: typo.body.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    WafaButton(
                      variant: WafaButtonVariant.icon,
                      compact: true,
                      icon: LucideIcons.x,
                      tooltip: 'Close Settings',
                      semanticLabel: 'Close Settings',
                      onPressed: widget.onClose,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  key: const Key('settings-detail'),
                  padding: EdgeInsets.all(metrics.sp24),
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 880),
                      child: _detailFor(_category),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CategoryRow extends StatefulWidget {
  const _CategoryRow({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final SettingsCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_CategoryRow> createState() => _CategoryRowState();
}

class _CategoryRowState extends State<_CategoryRow> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    final bg = widget.selected
        ? colors.bgSelected
        : _hovered
        ? colors.bgHover
        : Colors.transparent;
    final fg = widget.selected || _hovered
        ? colors.textPrimary
        : colors.textSecondary;

    return Semantics(
      button: true,
      selected: widget.selected,
      label: 'Open ${widget.category.label} settings',
      excludeSemantics: true,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap();
              return null;
            },
          ),
        },
        child: MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            onTap: widget.onTap,
            child: AnimatedContainer(
              duration: disableMotion ? Duration.zero : metrics.motionStandard,
              curve: Curves.easeOut,
              margin: EdgeInsets.only(bottom: metrics.sp4 / 2),
              padding: EdgeInsets.symmetric(
                horizontal: metrics.sp12,
                vertical: metrics.sp8 + metrics.sp4 / 2,
              ),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(metrics.radiusMedium),
                border: Border.all(
                  color: _focused || widget.selected
                      ? colors.accentSky
                      : Colors.transparent,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    widget.category.icon,
                    size: metrics.iconSm,
                    color: widget.selected
                        ? colors.accentSky
                        : colors.textMuted,
                  ),
                  SizedBox(width: metrics.sp12),
                  Expanded(
                    child: Text(
                      widget.category.label,
                      style: typo.small.copyWith(
                        color: fg,
                        fontWeight: widget.selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
