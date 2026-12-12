import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/widgets/widgets.dart';
import '../application/worktree_controller.dart';
import 'worktree_manager_dialog.dart';

/// Active worktrees pill shown in the project header bar.
///
/// Renders only when an absolute project path is active; tapping it opens the
/// worktree manager modal (create / merge & cleanup / discard).
class WorktreePill extends ConsumerWidget {
  const WorktreePill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectPath = ref.watch(
      worktreeProjectPathProvider,
    );
    if (projectPath.isEmpty) return const SizedBox.shrink();

    final state = ref.watch(worktreeControllerProvider);
    final count = state.featureCount;
    final isLoading = state.isLoading && !state.hasLoaded;
    final label = isLoading
        ? 'Worktrees…'
        : count > 0
            ? 'Worktrees · $count'
            : 'Worktrees';

    return WafaButton(
      variant: WafaButtonVariant.secondary,
      compact: true,
      icon: LucideIcons.gitFork,
      label: label,
      tooltip: 'Manage Git worktrees (${state.worktrees.length} total)',
      semanticLabel: 'Manage Git worktrees',
      onPressed:
          state.isBusy ? null : () => showWorktreeManagerDialog(context),
    );
  }
}
