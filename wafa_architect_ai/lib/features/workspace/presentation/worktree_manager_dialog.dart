import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/utils/posix_path.dart';
import '../../../core/widgets/widgets.dart';
import '../application/worktree_controller.dart';
import '../domain/worktree_models.dart';
import 'worktree_dialogs.dart';

/// Opens the worktree manager modal.
Future<void> showWorktreeManagerDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (_) => const WorktreeManagerDialog(),
  );
}

/// Lists active Git worktrees with create / merge / discard actions.
class WorktreeManagerDialog extends ConsumerStatefulWidget {
  const WorktreeManagerDialog({super.key});

  @override
  ConsumerState<WorktreeManagerDialog> createState() =>
      _WorktreeManagerDialogState();
}

class _WorktreeManagerDialogState extends ConsumerState<WorktreeManagerDialog> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(worktreeControllerProvider.notifier).refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final state = ref.watch(worktreeControllerProvider);

    return WafaModalShell(
      icon: LucideIcons.gitFork,
      title: 'Git Worktrees',
      subtitle: state.projectPath == null
          ? 'No active project'
          : truncatePosixPath(state.projectPath!),
      width: 560,
      actions: [
        WafaButton(
          variant: WafaButtonVariant.icon,
          compact: true,
          icon: LucideIcons.refreshCw,
          tooltip: 'Refresh worktrees',
          semanticLabel: 'Refresh worktrees',
          onPressed: state.isBusy
              ? null
              : () => ref.read(worktreeControllerProvider.notifier).refresh(),
        ),
        WafaButton(
          variant: WafaButtonVariant.primary,
          compact: true,
          icon: LucideIcons.plus,
          label: 'New Feature Worktree',
          onPressed: state.isBusy
              ? null
              : () => showDialog<void>(
                    context: context,
                    builder: (_) => const NewWorktreeDialog(),
                  ),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.isLoading && !state.hasLoaded)
            Padding(
              padding: EdgeInsets.symmetric(vertical: metrics.sp16),
              child: Row(
                children: [
                  Icon(
                    LucideIcons.loader2,
                    size: metrics.iconSm,
                    color: colors.accentSky,
                  ),
                  SizedBox(width: metrics.sp8),
                  Text('Loading worktrees…', style: typo.small),
                ],
              ),
            )
          else if (state.worktrees.isEmpty)
            WafaEmptyState(
              compact: true,
              icon: LucideIcons.gitFork,
              title: 'No worktrees yet',
              description:
                  'Create an isolated feature worktree to run parallel agents '
                  'without branch conflicts.',
            )
          else
            for (final worktree in state.worktrees) ...[
              _WorktreeRow(worktree: worktree, busy: state.isBusy),
              if (worktree != state.worktrees.last) SizedBox(height: metrics.sp8),
            ],
        ],
      ),
    );
  }
}

class _WorktreeRow extends StatelessWidget {
  const _WorktreeRow({required this.worktree, required this.busy});

  final WorktreeInfo worktree;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: metrics.sp12,
        vertical: metrics.sp8 + metrics.sp4 / 2,
      ),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(metrics.radiusMedium),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Row(
        children: [
          Icon(
            worktree.isMain ? LucideIcons.gitBranch : LucideIcons.gitFork,
            size: metrics.iconSm,
            color: worktree.isMain ? colors.textMuted : colors.accentSky,
          ),
          SizedBox(width: metrics.sp8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        worktree.branchLabel,
                        style: typo.uiLabel.copyWith(color: colors.textPrimary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(width: metrics.sp8),
                    WafaChip(
                      label: worktree.isMain ? 'main' : 'feature',
                      tone: worktree.isMain
                          ? WafaChipTone.neutral
                          : WafaChipTone.sky,
                    ),
                    if (worktree.shortHead.isNotEmpty) ...[
                      SizedBox(width: metrics.sp8),
                      Text(
                        worktree.shortHead,
                        style: typo.codeSmall.copyWith(color: colors.textMuted),
                      ),
                    ],
                  ],
                ),
                SizedBox(height: metrics.sp4 / 2),
                Text(
                  worktree.worktreePath,
                  style: typo.micro,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (!worktree.isMain) ...[
            SizedBox(width: metrics.sp8),
            WafaButton(
              variant: WafaButtonVariant.secondary,
              compact: true,
              icon: LucideIcons.gitMerge,
              label: 'Merge & Cleanup',
              onPressed: busy
                  ? null
                  : () => showDialog<void>(
                        context: context,
                        builder: (_) => MergeWorktreeDialog(worktree: worktree),
                      ),
            ),
            SizedBox(width: metrics.sp8),
            WafaButton(
              variant: WafaButtonVariant.icon,
              compact: true,
              icon: LucideIcons.trash2,
              tooltip: 'Discard worktree',
              semanticLabel: 'Discard worktree ${worktree.branchLabel}',
              foregroundOverride: colors.statusError,
              onPressed: busy
                  ? null
                  : () => showDialog<void>(
                        context: context,
                        builder: (_) =>
                            DiscardWorktreeDialog(worktree: worktree),
                      ),
            ),
          ],
        ],
      ),
    );
  }
}
