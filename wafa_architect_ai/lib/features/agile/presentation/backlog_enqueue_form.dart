import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../application/backlog_controller.dart';
import '../domain/agile_models.dart';

/// Quick enqueue form: title, requirements, priority, and execution mode.
class BacklogEnqueueForm extends ConsumerStatefulWidget {
  const BacklogEnqueueForm({super.key});

  @override
  ConsumerState<BacklogEnqueueForm> createState() => _BacklogEnqueueFormState();
}

class _BacklogEnqueueFormState extends ConsumerState<BacklogEnqueueForm> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _requirementsController =
      TextEditingController();
  BacklogPriority _priority = BacklogPriority.high;
  BacklogExecutionMode _mode = BacklogExecutionMode.sdlc;
  String? _error;

  @override
  void dispose() {
    _titleController.dispose();
    _requirementsController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Enter a feature title to queue it.');
      return;
    }
    setState(() => _error = null);
    final item = await ref.read(backlogControllerProvider.notifier).enqueue(
          title: title,
          requirements: _requirementsController.text.trim(),
          priority: _priority,
          executionMode: _mode,
        );
    if (!mounted) return;
    if (item != null) {
      _titleController.clear();
      _requirementsController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final isBusy = ref.watch(backlogControllerProvider).isBusy;

    return Container(
      padding: EdgeInsets.all(metrics.sp12),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(metrics.radiusMedium),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('QUEUE NEXT FEATURE', style: typo.sectionLabel),
          SizedBox(height: metrics.sp12),
          WafaLabeledField(
            label: 'TITLE',
            controller: _titleController,
            hintText: 'Subscription analytics screen',
            enabled: !isBusy,
          ),
          SizedBox(height: metrics.sp12),
          WafaLabeledField(
            label: 'REQUIREMENTS / ACCEPTANCE CRITERIA',
            controller: _requirementsController,
            hintText: 'Build signup endpoint, Zod validation, and Flutter UI…',
            maxLines: 3,
            enabled: !isBusy,
          ),
          SizedBox(height: metrics.sp12),
          _SelectorRow(
            label: 'PRIORITY',
            children: [
              for (final p in BacklogPriority.values)
                WafaButton(
                  variant: WafaButtonVariant.secondary,
                  compact: true,
                  active: p == _priority,
                  label: p.label,
                  onPressed: isBusy ? null : () => setState(() => _priority = p),
                ),
            ],
          ),
          SizedBox(height: metrics.sp8),
          _SelectorRow(
            label: 'EXECUTION MODE',
            children: [
              for (final m in BacklogExecutionMode.values)
                WafaButton(
                  variant: WafaButtonVariant.secondary,
                  compact: true,
                  active: m == _mode,
                  label: m.label,
                  onPressed: isBusy ? null : () => setState(() => _mode = m),
                ),
            ],
          ),
          if (_error != null) ...[
            SizedBox(height: metrics.sp8),
            Text(
              _error!,
              style: typo.small.copyWith(color: colors.statusError),
            ),
          ],
          SizedBox(height: metrics.sp12),
          Align(
            alignment: Alignment.centerRight,
            child: WafaButton(
              variant: WafaButtonVariant.primary,
              compact: true,
              icon: LucideIcons.plus,
              label: isBusy ? 'Queueing…' : 'Queue Feature',
              onPressed: isBusy ? null : _submit,
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectorRow extends StatelessWidget {
  const _SelectorRow({required this.label, required this.children});

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Row(
      children: [
        SizedBox(
          width: metrics.sp32 * 4,
          child: Text(
            label,
            style: typo.micro.copyWith(color: colors.textMuted),
          ),
        ),
        Expanded(
          child: Wrap(
            spacing: metrics.sp8,
            runSpacing: metrics.sp4,
            children: children,
          ),
        ),
      ],
    );
  }
}
