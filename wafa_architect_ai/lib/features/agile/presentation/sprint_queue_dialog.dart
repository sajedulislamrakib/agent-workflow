import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/utils/posix_path.dart';
import '../../../core/widgets/widgets.dart';
import '../application/backlog_controller.dart';
import 'backlog_enqueue_form.dart';
import 'backlog_item_row.dart';

/// Agile sprint backlog modal: enqueue form + sequential/Kanban queue list
/// with pause / resume control.
class SprintQueueDialog extends ConsumerStatefulWidget {
  const SprintQueueDialog({super.key});

  @override
  ConsumerState<SprintQueueDialog> createState() => _SprintQueueDialogState();
}

class _SprintQueueDialogState extends ConsumerState<SprintQueueDialog> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(backlogControllerProvider.notifier).refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final state = ref.watch(backlogControllerProvider);

    return WafaModalShell(
      icon: LucideIcons.listTodo,
      title: 'Sprint Queue',
      subtitle: state.projectPath == null
          ? 'No active project'
          : truncatePosixPath(state.projectPath!),
      width: 620,
      actions: [
        WafaButton(
          variant: WafaButtonVariant.secondary,
          compact: true,
          active: state.isPaused,
          icon: state.isPaused ? LucideIcons.play : LucideIcons.pause,
          label: state.isPaused ? 'Resume Queue' : 'Pause Queue',
          onPressed: state.isBusy
              ? null
              : () => ref
                  .read(backlogControllerProvider.notifier)
                  .setPaused(!state.isPaused),
        ),
        WafaButton(
          variant: WafaButtonVariant.icon,
          compact: true,
          icon: LucideIcons.refreshCw,
          tooltip: 'Refresh queue',
          semanticLabel: 'Refresh sprint queue',
          onPressed: state.isBusy
              ? null
              : () => ref.read(backlogControllerProvider.notifier).refresh(),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const BacklogEnqueueForm(),
          SizedBox(height: metrics.sp16),
          if (state.isLoading && !state.hasLoaded)
            Row(
              children: [
                Icon(
                  LucideIcons.loader2,
                  size: metrics.iconSm,
                  color: colors.accentSky,
                ),
                SizedBox(width: metrics.sp8),
                Text('Loading sprint queue…', style: typo.small),
              ],
            )
          else if (state.items.isEmpty)
            WafaEmptyState(
              compact: true,
              icon: LucideIcons.listTodo,
              title: 'Queue is empty',
              description:
                  'Queue the next feature while the agent finishes the current '
                  'one — it auto-starts without file conflicts.',
            )
          else ...[
            if (state.inProgressItems.isNotEmpty) ...[
              BacklogSectionHeader(
                icon: LucideIcons.loader2,
                label: 'IN PROGRESS',
                count: state.activeCount,
              ),
              for (final item in state.inProgressItems) ...[
                BacklogItemRow(item: item, busy: state.isBusy),
                SizedBox(height: metrics.sp8),
              ],
            ],
            if (state.queuedItems.isNotEmpty) ...[
              BacklogSectionHeader(
                icon: LucideIcons.listOrdered,
                label: 'QUEUED',
                count: state.queuedCount,
              ),
              for (final item in state.queuedItems) ...[
                BacklogItemRow(item: item, busy: state.isBusy),
                SizedBox(height: metrics.sp8),
              ],
            ],
            if (state.completedItems.isNotEmpty)
              BacklogSectionHeader(
                icon: LucideIcons.checkCircle2,
                label: 'COMPLETED',
                count: state.completedItems.length,
              ),
            for (final item in state.completedItems) ...[
              BacklogItemRow(item: item, busy: state.isBusy),
              SizedBox(height: metrics.sp8),
            ],
          ],
        ],
      ),
    );
  }
}
