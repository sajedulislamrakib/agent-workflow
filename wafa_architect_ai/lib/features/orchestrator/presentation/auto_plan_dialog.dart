import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../application/orchestrator_controller.dart';

/// "Auto-Plan Project" dialog (the `/plan` trigger): describe a goal and let the
/// orchestrator produce a multi-wave execution blueprint.
class AutoPlanDialog extends ConsumerStatefulWidget {
  const AutoPlanDialog({super.key});

  @override
  ConsumerState<AutoPlanDialog> createState() => _AutoPlanDialogState();
}

class _AutoPlanDialogState extends ConsumerState<AutoPlanDialog> {
  final TextEditingController _goal = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _goal.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_goal.text.trim().isEmpty) return;
    setState(() => _busy = true);
    final plan =
        await ref.read(orchestratorControllerProvider.notifier).generatePlan(
              _goal.text,
            );
    if (!mounted) return;
    if (plan != null) {
      Navigator.of(context).maybePop();
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final metrics = context.wafaMetrics;

    return WafaModalShell(
      icon: LucideIcons.network,
      title: 'Auto-Plan Project',
      subtitle: 'Generate a multi-wave execution blueprint (/plan)',
      actions: [
        WafaButton(
          variant: WafaButtonVariant.secondary,
          compact: true,
          label: 'Cancel',
          onPressed: _busy ? null : () => Navigator.of(context).maybePop(),
        ),
        WafaButton(
          variant: WafaButtonVariant.primary,
          compact: true,
          icon: LucideIcons.sparkles,
          label: _busy ? 'Planning…' : 'Generate Plan',
          onPressed: _busy ? null : _submit,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WafaLabeledField(
            label: 'PROJECT GOAL',
            controller: _goal,
            hintText: 'Ship authenticated checkout with Stripe + order history',
            autofocus: true,
            maxLines: 3,
            enabled: !_busy,
            onSubmitted: (_) => _submit(),
          ),
          SizedBox(height: metrics.sp12),
          Text(
            'The orchestrator analyses the codebase, drafts the architecture, and '
            'decomposes the goal into dependency-ordered waves. Nothing runs '
            'until you approve the plan.',
            style: context.wafaType.small,
          ),
        ],
      ),
    );
  }
}
