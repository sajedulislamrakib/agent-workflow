import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/chat_models.dart';

/// Interactive 4-phase Blueprint card with collapsible phases, inline revision
/// input, Copy Plan, and Approve & Build live progress.
class BlueprintCard extends StatefulWidget {
  const BlueprintCard({
    super.key,
    required this.blueprint,
    required this.onApprove,
    required this.onRequestRevision,
    required this.onCopyPlan,
  });

  final BlueprintData blueprint;
  final ValueChanged<String> onApprove;
  final void Function(String blueprintId, String feedback) onRequestRevision;
  final ValueChanged<BlueprintData> onCopyPlan;

  @override
  State<BlueprintCard> createState() => _BlueprintCardState();
}

class _BlueprintCardState extends State<BlueprintCard> {
  final Map<String, bool> _expandedPhases = {
    'p1': true,
    'p2': true,
    'p3': true,
    'p4': false,
  };
  bool _revisionOpen = false;
  final TextEditingController _revisionController = TextEditingController();
  final FocusNode _revisionFocus = FocusNode();

  @override
  void dispose() {
    _revisionController.dispose();
    _revisionFocus.dispose();
    super.dispose();
  }

  void _submitRevision() {
    final cleaned = _revisionController.text.trim();
    if (cleaned.isEmpty) return;
    widget.onRequestRevision(widget.blueprint.id, cleaned);
    _revisionController.clear();
    setState(() => _revisionOpen = false);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final bp = widget.blueprint;

    final statusTone = switch (bp.status) {
      BlueprintStatus.draft => WafaChipTone.neutral,
      BlueprintStatus.awaitingApproval => WafaChipTone.amber,
      BlueprintStatus.building => WafaChipTone.sky,
      BlueprintStatus.done => WafaChipTone.success,
    };

    return Container(
      margin: EdgeInsets.only(top: metrics.sp16),
      decoration: BoxDecoration(
        color: colors.bgElevated,
        borderRadius: BorderRadius.circular(metrics.radiusLarge),
        border: Border.all(color: colors.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Padding(
            padding: EdgeInsets.all(metrics.sp16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: metrics.compactHeight,
                  height: metrics.compactHeight,
                  decoration: BoxDecoration(
                    color: colors.tintFill(colors.accentSky),
                    borderRadius: BorderRadius.circular(metrics.radiusSmall),
                    border: Border.all(
                      color: colors.tintBorder(colors.accentSky),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    LucideIcons.layers,
                    size: metrics.iconMd,
                    color: colors.accentSky,
                  ),
                ),
                SizedBox(width: metrics.sp12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bp.projectName,
                        style: typo.body.copyWith(fontWeight: FontWeight.w600),
                      ),
                      SizedBox(height: metrics.sp4 / 2),
                      Text(bp.summary, style: typo.small),
                    ],
                  ),
                ),
                SizedBox(width: metrics.sp12),
                Wrap(
                  spacing: metrics.sp4 + metrics.sp4 / 2,
                  runSpacing: metrics.sp4,
                  children: [
                    for (final tag in bp.stack) WafaChip(label: tag),
                    WafaChip(label: bp.status.label, tone: statusTone),
                  ],
                ),
              ],
            ),
          ),
          if (bp.revisionNote != null && bp.revisionNote!.isNotEmpty)
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: metrics.sp16,
                vertical: metrics.sp8,
              ),
              decoration: BoxDecoration(
                color: colors.tintFill(colors.accentAmber),
                border: Border(
                  top: BorderSide(color: colors.borderSubtle),
                ),
              ),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: 'Revision requested: ',
                      style: typo.small.copyWith(
                        color: colors.accentAmber,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    TextSpan(
                      text: bp.revisionNote!,
                      style: typo.small.copyWith(color: colors.textPrimary),
                    ),
                  ],
                ),
              ),
            ),
          // Collapsible phases
          for (final phase in bp.phases)
            _BlueprintPhaseSection(
              phase: phase,
              expanded: _expandedPhases[phase.id] ?? false,
              onToggle: () {
                setState(() {
                  _expandedPhases[phase.id] =
                      !(_expandedPhases[phase.id] ?? false);
                });
              },
            ),
          // Inline revision textbox
          if (_revisionOpen)
            Container(
              padding: EdgeInsets.all(metrics.sp12),
              decoration: BoxDecoration(
                color: colors.bgSurface,
                border: Border(
                  top: BorderSide(color: colors.borderSubtle),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('REVISION INSTRUCTIONS', style: typo.sectionLabel),
                  SizedBox(height: metrics.sp8),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: metrics.controlHeight,
                          padding:
                              EdgeInsets.symmetric(horizontal: metrics.sp12),
                          decoration: BoxDecoration(
                            color: colors.bgElevated,
                            borderRadius:
                                BorderRadius.circular(metrics.radiusSmall),
                            border: Border.all(color: colors.borderStrong),
                          ),
                          alignment: Alignment.centerLeft,
                          child: TextField(
                            key: const Key('blueprint-revision-field'),
                            controller: _revisionController,
                            focusNode: _revisionFocus,
                            autofocus: true,
                            onSubmitted: (_) => _submitRevision(),
                            style:
                                typo.small.copyWith(color: colors.textPrimary),
                            decoration: InputDecoration(
                              isDense: true,
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.zero,
                              hintText:
                                  'e.g., Split Phase 3 into separate auth and SSE stream providers...',
                              hintStyle:
                                  typo.small.copyWith(color: colors.textMuted),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: metrics.sp8),
                      WafaButton(
                        variant: WafaButtonVariant.primary,
                        compact: true,
                        label: 'Submit Revision',
                        onPressed: _submitRevision,
                      ),
                      SizedBox(width: metrics.sp4),
                      WafaButton(
                        variant: WafaButtonVariant.ghost,
                        compact: true,
                        label: 'Cancel',
                        onPressed: () => setState(() => _revisionOpen = false),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          // Footer actions
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: metrics.sp16,
              vertical: metrics.sp8 + metrics.sp4 / 2,
            ),
            decoration: BoxDecoration(
              color: colors.bgSurface.withValues(alpha: 0.5),
              border: Border(top: BorderSide(color: colors.borderSubtle)),
            ),
            child: Row(
              children: [
                WafaButton(
                  variant: WafaButtonVariant.primary,
                  compact: true,
                  icon: switch (bp.status) {
                    BlueprintStatus.building => LucideIcons.loader2,
                    BlueprintStatus.done => LucideIcons.checkCircle2,
                    _ => LucideIcons.play,
                  },
                  label: switch (bp.status) {
                    BlueprintStatus.building => 'Building Phases...',
                    BlueprintStatus.done => 'Build Complete',
                    _ => 'Approve & Build',
                  },
                  tooltip: 'Approve & Build Blueprint',
                  shortcut: 'Cmd+Enter',
                  onPressed: (bp.status == BlueprintStatus.building ||
                          bp.status == BlueprintStatus.done)
                      ? null
                      : () => widget.onApprove(bp.id),
                ),
                SizedBox(width: metrics.sp8),
                WafaButton(
                  variant: WafaButtonVariant.secondary,
                  compact: true,
                  icon: LucideIcons.messageSquareDiff,
                  label: 'Request Revision',
                  onPressed: () => setState(() => _revisionOpen = !_revisionOpen),
                ),
                const Spacer(),
                WafaButton(
                  variant: WafaButtonVariant.ghost,
                  compact: true,
                  icon: LucideIcons.copy,
                  label: 'Copy Plan',
                  onPressed: () => widget.onCopyPlan(bp),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BlueprintPhaseSection extends StatelessWidget {
  const _BlueprintPhaseSection({
    required this.phase,
    required this.expanded,
    required this.onToggle,
  });

  final BlueprintPhase phase;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    final completedCount = phase.items.where((i) => i.done).length;
    final statusIcon = switch (phase.status) {
      PhaseStatus.done => Icon(
          LucideIcons.checkCircle2,
          size: metrics.iconMd,
          color: colors.statusSuccess,
        ),
      PhaseStatus.running => Icon(
          LucideIcons.loader2,
          size: metrics.iconMd,
          color: colors.accentSky,
        ),
      PhaseStatus.pending => Icon(
          LucideIcons.circle,
          size: metrics.iconMd,
          color: colors.textMuted,
        ),
    };

    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.borderSubtle)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onToggle,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: metrics.sp16,
                vertical: metrics.sp8 + metrics.sp4 / 2,
              ),
              child: Row(
                children: [
                  Icon(
                    expanded
                        ? LucideIcons.chevronDown
                        : LucideIcons.chevronRight,
                    size: metrics.iconSm,
                    color: colors.textMuted,
                  ),
                  SizedBox(width: metrics.sp8),
                  statusIcon,
                  SizedBox(width: metrics.sp8),
                  Expanded(
                    child: Text(
                      'Phase ${phase.number} · ${phase.title}',
                      style: typo.bodyMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  SizedBox(width: metrics.sp12),
                  Text(
                    '$completedCount/${phase.items.length} tasks',
                    style: typo.micro.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  SizedBox(width: metrics.sp12),
                  Text(
                    '${phase.fileCount} files',
                    style: typo.micro.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (expanded)
            Container(
              color: colors.bgSurface.withValues(alpha: 0.6),
              padding: EdgeInsets.fromLTRB(
                metrics.sp32 + metrics.sp12,
                metrics.sp8 + metrics.sp4 / 2,
                metrics.sp16,
                metrics.sp8 + metrics.sp4 / 2,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < phase.items.length; i++) ...[
                    if (i > 0) SizedBox(height: metrics.sp4 + metrics.sp4 / 2),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: EdgeInsets.only(top: metrics.sp4 / 2),
                          child: Icon(
                            phase.items[i].done
                                ? LucideIcons.checkCircle2
                                : LucideIcons.circle,
                            size: metrics.iconSm,
                            color: phase.items[i].done
                                ? colors.statusSuccess
                                : colors.textMuted,
                          ),
                        ),
                        SizedBox(width: metrics.sp8),
                        Expanded(
                          child: Text(
                            phase.items[i].label,
                            style: typo.small.copyWith(
                              color: phase.items[i].done
                                  ? colors.textSecondary
                                  : colors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
