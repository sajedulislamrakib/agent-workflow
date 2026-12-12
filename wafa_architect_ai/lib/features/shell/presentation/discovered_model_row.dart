import 'package:flutter/material.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../engine/domain/agent_role.dart';

/// One selectable discovered model with per-model tier/reasoning chips.
class DiscoveredModelRow extends StatelessWidget {
  const DiscoveredModelRow({
    super.key,
    required this.model,
    required this.selected,
    required this.tier,
    required this.effort,
    required this.onSelectedChanged,
    required this.onTierChanged,
    required this.onEffortChanged,
  });

  final DiscoveredModel model;
  final bool selected;
  final String tier;
  final ReasoningEffort effort;
  final ValueChanged<bool> onSelectedChanged;
  final ValueChanged<String> onTierChanged;
  final ValueChanged<ReasoningEffort> onEffortChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: metrics.sp12,
        vertical: metrics.sp8,
      ),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(metrics.radiusSmall),
        border: Border.all(
          color: selected ? colors.accentSky : colors.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Checkbox(
                value: selected,
                activeColor: colors.accentSky,
                onChanged: (value) => onSelectedChanged(value ?? false),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      model.id,
                      style: typo.codeSmall.copyWith(color: colors.textPrimary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (model.label != model.id || model.contextLength != null)
                      Text(
                        [
                          if (model.label != model.id) model.label,
                          if (model.contextLength != null)
                            '${model.contextLength} ctx',
                        ].join(' · '),
                        style: typo.micro,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (selected) ...[
            SizedBox(height: metrics.sp4),
            Wrap(
              spacing: metrics.sp4,
              runSpacing: metrics.sp4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('Tier', style: typo.micro),
                for (final t in const ['fast', 'coding', 'architect'])
                  WafaChip(
                    label: t,
                    tone: t == tier ? WafaChipTone.sky : WafaChipTone.neutral,
                    onTap: () => onTierChanged(t),
                  ),
                SizedBox(width: metrics.sp8),
                Text('Reasoning', style: typo.micro),
                for (final e in ReasoningEffort.values)
                  WafaChip(
                    label: e.label,
                    tone: e == effort ? WafaChipTone.sky : WafaChipTone.neutral,
                    onTap: () => onEffortChanged(e),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
