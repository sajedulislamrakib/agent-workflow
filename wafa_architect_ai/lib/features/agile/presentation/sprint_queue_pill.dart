import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/widgets/widgets.dart';
import '../application/backlog_controller.dart';
import 'sprint_queue_dialog.dart';

/// Opens the Agile sprint queue modal.
Future<void> showSprintQueueDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (_) => const SprintQueueDialog(),
  );
}

/// Compact top-bar badge summarizing the active/queued sprint backlog.
class SprintQueuePill extends ConsumerWidget {
  const SprintQueuePill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectPath = ref.watch(backlogProjectPathProvider);
    if (projectPath.isEmpty) return const SizedBox.shrink();

    final state = ref.watch(backlogControllerProvider);
    return WafaButton(
      variant: WafaButtonVariant.secondary,
      compact: true,
      icon: LucideIcons.listTodo,
      label: sprintQueueBadgeLabel(state),
      active: state.hasQueue,
      tooltip: 'Agile sprint backlog queue',
      semanticLabel: 'Sprint queue',
      onPressed: state.isBusy ? null : () => showSprintQueueDialog(context),
    );
  }
}

/// `1 Active • 2 Queued` style badge label for the sprint queue pill.
String sprintQueueBadgeLabel(BacklogState state) {
  final parts = <String>[
    if (state.activeCount > 0) '${state.activeCount} Active',
    if (state.queuedCount > 0) '${state.queuedCount} Queued',
  ];
  return parts.isEmpty ? 'Sprint Queue' : parts.join(' • ');
}
