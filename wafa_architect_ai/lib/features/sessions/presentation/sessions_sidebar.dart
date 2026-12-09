import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/utils/date_buckets.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/session_models.dart';
import 'session_row.dart';

/// Left 280px collapsible sidebar displaying searchable, date-grouped sessions.
class SessionsSidebar extends StatelessWidget {
  const SessionsSidebar({
    super.key,
    required this.sessions,
    required this.activeSessionId,
    required this.searchController,
    required this.searchFocusNode,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.onSelectSession,
    required this.onNewSession,
    required this.onTogglePin,
    required this.onRenameSession,
    required this.onDeleteSession,
    required this.onOpenSettings,
    required this.onToggleStateSwitcher,
    this.hasNonIdlePreset = false,
    this.isLoading = false,
  });

  final List<SessionItem> sessions;
  final String? activeSessionId;
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onSelectSession;
  final VoidCallback onNewSession;
  final ValueChanged<String> onTogglePin;
  final void Function(String id, String title) onRenameSession;
  final ValueChanged<String> onDeleteSession;
  final VoidCallback onOpenSettings;
  final VoidCallback onToggleStateSwitcher;
  final bool hasNonIdlePreset;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    final groups = groupAndFilterSessions(sessions, searchQuery);

    return Container(
      decoration: BoxDecoration(
        color: colors.bgSurface,
        border: Border(
          right: BorderSide(
            color: colors.borderSubtle,
            width: metrics.borderWidth,
          ),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              metrics.sp12,
              metrics.sp12,
              metrics.sp12,
              metrics.sp8,
            ),
            child: WafaSearchField(
              controller: searchController,
              focusNode: searchFocusNode,
              placeholder: 'Search discussions',
              semanticLabel: 'Search discussions',
              onChanged: onSearchChanged,
            ),
          ),
          Expanded(
            child: _buildListBody(context, groups),
          ),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: metrics.sp8 + metrics.sp4 / 2,
              vertical: metrics.sp8,
            ),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: colors.borderSubtle,
                  width: metrics.borderWidth,
                ),
              ),
            ),
            child: Row(
              children: [
                WafaButton(
                  variant: WafaButtonVariant.icon,
                  icon: LucideIcons.settings,
                  tooltip: 'Settings',
                  semanticLabel: 'Open Settings',
                  onPressed: onOpenSettings,
                ),
                SizedBox(width: metrics.sp4),
                WafaButton(
                  variant: WafaButtonVariant.secondary,
                  compact: true,
                  icon: LucideIcons.slidersHorizontal,
                  label: 'States',
                  tooltip: 'Switch UI preview state',
                  foregroundOverride:
                      hasNonIdlePreset ? colors.accentAmber : null,
                  borderColorOverride: hasNonIdlePreset
                      ? colors.tintBorder(colors.accentAmber)
                      : null,
                  onPressed: onToggleStateSwitcher,
                ),
                const Spacer(),
                Text(
                  'v1.4.2',
                  style: typo.micro.copyWith(
                    color: colors.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListBody(BuildContext context, List<SessionGroup> groups) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    if (isLoading) {
      return Padding(
        padding: EdgeInsets.all(metrics.sp12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            WafaSkeletonLine(width: metrics.sp32 * 2, height: metrics.sp12),
            SizedBox(height: metrics.sp8),
            _SkeletonSessionCard(colors: colors, metrics: metrics),
            SizedBox(height: metrics.sp8),
            _SkeletonSessionCard(colors: colors, metrics: metrics),
            SizedBox(height: metrics.sp16),
            WafaSkeletonLine(width: metrics.sp32 * 2.5, height: metrics.sp12),
            SizedBox(height: metrics.sp8),
            _SkeletonSessionCard(colors: colors, metrics: metrics),
          ],
        ),
      );
    }

    if (sessions.isEmpty) {
      return WafaEmptyState(
        compact: true,
        icon: LucideIcons.messageSquarePlus,
        title: 'No discussions yet',
        description:
            'Start an architecture review, scaffold a workspace, or inspect a repository.',
        action: WafaButton(
          variant: WafaButtonVariant.secondary,
          compact: true,
          label: 'Start Session',
          onPressed: onNewSession,
        ),
      );
    }

    if (groups.isEmpty) {
      return WafaEmptyState(
        compact: true,
        icon: LucideIcons.search,
        title: 'No matching discussions',
        description: 'No session matches "$searchQuery".',
        action: WafaButton(
          variant: WafaButtonVariant.ghost,
          compact: true,
          label: 'Clear filter',
          onPressed: () {
            searchController.clear();
            onSearchChanged('');
          },
        ),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.symmetric(
        horizontal: metrics.sp8,
        vertical: metrics.sp4,
      ),
      itemCount: groups.length,
      itemBuilder: (context, index) {
        final group = groups[index];
        return Padding(
          padding: EdgeInsets.only(bottom: metrics.sp16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  metrics.sp8,
                  0,
                  metrics.sp8,
                  metrics.sp4 + metrics.sp4 / 2,
                ),
                child: Text(
                  group.bucket.label.toUpperCase(),
                  style: typo.sectionLabel,
                ),
              ),
              for (final session in group.sessions)
                SessionRow(
                  key: ValueKey('session-${session.id}'),
                  session: session,
                  selected: session.id == activeSessionId,
                  onSelect: () => onSelectSession(session.id),
                  onTogglePin: () => onTogglePin(session.id),
                  onRename: (next) => onRenameSession(session.id, next),
                  onDelete: () => onDeleteSession(session.id),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SkeletonSessionCard extends StatelessWidget {
  const _SkeletonSessionCard({
    required this.colors,
    required this.metrics,
  });

  final WafaColors colors;
  final WafaMetrics metrics;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(metrics.sp8 + metrics.sp4 / 2),
      decoration: BoxDecoration(
        color: colors.bgElevated.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(metrics.radiusSmall),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WafaSkeletonLine(width: metrics.sp32 * 5.5, height: metrics.sp12),
          SizedBox(height: metrics.sp8),
          WafaSkeletonLine(
            width: metrics.sp32 * 3,
            height: metrics.sp8 + metrics.sp4 / 2,
          ),
        ],
      ),
    );
  }
}
