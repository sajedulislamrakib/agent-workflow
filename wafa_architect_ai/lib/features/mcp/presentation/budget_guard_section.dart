import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../application/budget_controller.dart';

/// "24/7 Budget Guard" settings section: daily/monthly limits, sliding window,
/// auto-downgrade toggle, and an ordered fallback model chain.
class BudgetGuardSection extends ConsumerStatefulWidget {
  const BudgetGuardSection({super.key});

  @override
  ConsumerState<BudgetGuardSection> createState() => _BudgetGuardSectionState();
}

class _BudgetGuardSectionState extends ConsumerState<BudgetGuardSection> {
  final TextEditingController _daily = TextEditingController();
  final TextEditingController _monthly = TextEditingController();
  final TextEditingController _window = TextEditingController();
  bool _autoDowngrade = true;
  List<String> _order = const [];
  bool _initialized = false;

  @override
  void dispose() {
    _daily.dispose();
    _monthly.dispose();
    _window.dispose();
    super.dispose();
  }

  String _fmt(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);

  Future<void> _save() async {
    final state = ref.read(budgetControllerProvider);
    final config = state.config.copyWith(
      dailyBudgetUsd:
          double.tryParse(_daily.text.trim()) ?? state.config.dailyBudgetUsd,
      monthlyBudgetUsd:
          double.tryParse(_monthly.text.trim()) ?? state.config.monthlyBudgetUsd,
      slidingWindowMessages:
          (int.tryParse(_window.text.trim()) ?? state.config.slidingWindowMessages)
              .clamp(1, 200),
      autoDowngradeOnBudget: _autoDowngrade,
      fallbackOrder: _order,
    );
    await ref.read(budgetControllerProvider.notifier).save(config);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final state = ref.watch(budgetControllerProvider);

    if (state.hasLoaded && !_initialized) {
      _initialized = true;
      _daily.text = _fmt(state.config.dailyBudgetUsd);
      _monthly.text = _fmt(state.config.monthlyBudgetUsd);
      _window.text = '${state.config.slidingWindowMessages}';
      _autoDowngrade = state.config.autoDowngradeOnBudget;
      _order = [...state.config.fallbackOrder];
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Budget guard',
                style: typo.sectionLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (state.isOffline)
              Text('offline defaults',
                  style: typo.micro.copyWith(color: colors.textMuted)),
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
              Row(
                children: [
                  Expanded(
                    child: WafaLabeledField(
                      label: 'DAILY LIMIT (USD)',
                      controller: _daily,
                      hintText: '1.5',
                    ),
                  ),
                  SizedBox(width: metrics.sp12),
                  Expanded(
                    child: WafaLabeledField(
                      label: 'MONTHLY LIMIT (USD)',
                      controller: _monthly,
                      hintText: '25',
                    ),
                  ),
                  SizedBox(width: metrics.sp12),
                  Expanded(
                    child: WafaLabeledField(
                      label: 'CONTEXT WINDOW (MESSAGES)',
                      controller: _window,
                      hintText: '14',
                    ),
                  ),
                ],
              ),
              SizedBox(height: metrics.sp12),
              Row(
                children: [
                  Icon(
                    LucideIcons.trendingDown,
                    size: metrics.iconSm,
                    color: _autoDowngrade ? colors.accentAmber : colors.textMuted,
                  ),
                  SizedBox(width: metrics.sp8),
                  Expanded(
                    child: Text(
                      'Auto-downgrade to fast/local models on budget threshold',
                      style: typo.small,
                    ),
                  ),
                  SizedBox(width: metrics.sp8),
                  WafaButton(
                    variant: WafaButtonVariant.secondary,
                    compact: true,
                    active: _autoDowngrade,
                    label: _autoDowngrade ? 'On' : 'Off',
                    onPressed: () =>
                        setState(() => _autoDowngrade = !_autoDowngrade),
                  ),
                ],
              ),
              SizedBox(height: metrics.sp16),
              Text('Fallback order', style: typo.sectionLabel),
              SizedBox(height: metrics.sp8),
              for (var i = 0; i < _order.length; i++)
                _FallbackRow(
                  index: i,
                  modelId: _order[i],
                  isFirst: i == 0,
                  isLast: i == _order.length - 1,
                  onMove: (delta) => ref
                      .read(budgetControllerProvider.notifier)
                      .moveFallback(i, delta),
                ),
            ],
          ),
        ),
        SizedBox(height: metrics.sp8),
        Align(
          alignment: Alignment.centerRight,
          child: WafaButton(
            variant: WafaButtonVariant.primary,
            compact: true,
            icon: LucideIcons.save,
            label: state.isBusy ? 'Saving…' : 'Save Budget Guard',
            onPressed: state.isBusy ? null : _save,
          ),
        ),
      ],
    );
  }
}

class _FallbackRow extends StatelessWidget {
  const _FallbackRow({
    required this.index,
    required this.modelId,
    required this.isFirst,
    required this.isLast,
    required this.onMove,
  });

  final int index;
  final String modelId;
  final bool isFirst;
  final bool isLast;
  final ValueChanged<int> onMove;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Container(
      margin: EdgeInsets.only(bottom: metrics.sp4 + metrics.sp4 / 2),
      padding: EdgeInsets.symmetric(
        horizontal: metrics.sp8 + metrics.sp4 / 2,
        vertical: metrics.sp4,
      ),
      decoration: BoxDecoration(
        color: colors.bgElevated,
        borderRadius: BorderRadius.circular(metrics.radiusSmall),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Row(
        children: [
          SizedBox(
            width: metrics.sp16,
            child: Text('${index + 1}', style: typo.micro),
          ),
          Expanded(
            child: Text(
              modelId,
              style: typo.codeSmall.copyWith(color: colors.textPrimary),
            ),
          ),
          WafaButton(
            variant: WafaButtonVariant.icon,
            compact: true,
            icon: LucideIcons.chevronUp,
            tooltip: 'Move up',
            semanticLabel: 'Move $modelId up',
            onPressed: isFirst ? null : () => onMove(-1),
          ),
          WafaButton(
            variant: WafaButtonVariant.icon,
            compact: true,
            icon: LucideIcons.chevronDown,
            tooltip: 'Move down',
            semanticLabel: 'Move $modelId down',
            onPressed: isLast ? null : () => onMove(1),
          ),
        ],
      ),
    );
  }
}
