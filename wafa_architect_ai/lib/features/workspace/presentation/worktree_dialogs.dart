import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../application/worktree_controller.dart';
import '../domain/worktree_models.dart';

/// Creates an isolated feature worktree (`POST /api/worktrees`).
class NewWorktreeDialog extends ConsumerStatefulWidget {
  const NewWorktreeDialog({super.key, this.initialBaseBranch = 'main'});

  final String initialBaseBranch;

  @override
  ConsumerState<NewWorktreeDialog> createState() => _NewWorktreeDialogState();
}

class _NewWorktreeDialogState extends ConsumerState<NewWorktreeDialog> {
  late final TextEditingController _nameController = TextEditingController();
  late final TextEditingController _baseController =
      TextEditingController(text: widget.initialBaseBranch);
  String? _error;
  bool _submitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _baseController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    if (!WorktreePaths.isSafeFeatureSlug(name)) {
      setState(() {
        _error = 'Enter a simple slug, e.g. sslcommerz-webhook (no slashes or "..").';
      });
      return;
    }
    final base = _baseController.text.trim().isEmpty
        ? widget.initialBaseBranch
        : _baseController.text.trim();
    setState(() {
      _submitting = true;
      _error = null;
    });
    final ok = await ref
        .read(worktreeControllerProvider.notifier)
        .createFeatureWorktree(featureName: name, baseBranch: base);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).maybePop();
    } else {
      setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return WafaModalShell(
      icon: LucideIcons.gitFork,
      title: 'New Feature Worktree',
      subtitle: 'Isolate parallel work in ../.<repo>-worktrees/<slug>',
      actions: [
        WafaButton(
          variant: WafaButtonVariant.secondary,
          compact: true,
          label: 'Cancel',
          onPressed:
              _submitting ? null : () => Navigator.of(context).maybePop(),
        ),
        WafaButton(
          variant: WafaButtonVariant.primary,
          compact: true,
          icon: LucideIcons.plus,
          label: _submitting ? 'Creating…' : 'Create Worktree',
          onPressed: _submitting ? null : _submit,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WafaLabeledField(
            label: 'FEATURE NAME',
            controller: _nameController,
            hintText: 'sslcommerz-webhook',
            autofocus: true,
            enabled: !_submitting,
            onSubmitted: (_) => _submit(),
          ),
          SizedBox(height: metrics.sp16),
          WafaLabeledField(
            label: 'BASE BRANCH',
            controller: _baseController,
            hintText: 'main',
            enabled: !_submitting,
            onSubmitted: (_) => _submit(),
          ),
          if (_error != null) ...[
            SizedBox(height: metrics.sp12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  LucideIcons.alertCircle,
                  size: metrics.iconSm,
                  color: colors.statusError,
                ),
                SizedBox(width: metrics.sp8),
                Expanded(
                  child: Text(
                    _error!,
                    style: typo.small.copyWith(color: colors.statusError),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Confirms merging a feature worktree into a target branch (`POST /api/worktrees/merge`).
class MergeWorktreeDialog extends ConsumerStatefulWidget {
  const MergeWorktreeDialog({
    super.key,
    required this.worktree,
    this.targetBranch = 'main',
  });

  final WorktreeInfo worktree;
  final String targetBranch;

  @override
  ConsumerState<MergeWorktreeDialog> createState() =>
      _MergeWorktreeDialogState();
}

class _MergeWorktreeDialogState extends ConsumerState<MergeWorktreeDialog> {
  bool _deleteBranch = true;
  bool _submitting = false;

  Future<void> _submit() async {
    setState(() => _submitting = true);
    final ok = await ref
        .read(worktreeControllerProvider.notifier)
        .mergeWorktree(
          widget.worktree,
          targetBranch: widget.targetBranch,
          deleteBranchAfterMerge: _deleteBranch,
        );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).maybePop();
    } else {
      setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return WafaModalShell(
      icon: LucideIcons.gitMerge,
      title: 'Merge & Cleanup',
      subtitle: 'Merge ${widget.worktree.branchLabel} into ${widget.targetBranch}',
      actions: [
        WafaButton(
          variant: WafaButtonVariant.secondary,
          compact: true,
          label: 'Cancel',
          onPressed:
              _submitting ? null : () => Navigator.of(context).maybePop(),
        ),
        WafaButton(
          variant: WafaButtonVariant.primary,
          compact: true,
          icon: LucideIcons.gitMerge,
          label: _submitting ? 'Merging…' : 'Merge & Cleanup',
          onPressed: _submitting ? null : _submit,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'The feature branch will be merged into ${widget.targetBranch} and the '
            'isolated worktree directory removed.',
            style: typo.small,
          ),
          SizedBox(height: metrics.sp12),
          _PathRow(label: 'Worktree', value: widget.worktree.worktreePath),
          SizedBox(height: metrics.sp8),
          _PathRow(label: 'Branch', value: widget.worktree.branchLabel),
          SizedBox(height: metrics.sp16),
          _ToggleRow(
            icon: LucideIcons.scissors,
            label: 'Delete feature branch after merge',
            value: _deleteBranch,
            onChanged: _submitting
                ? null
                : (v) => setState(() => _deleteBranch = v),
          ),
        ],
      ),
    );
  }
}

/// Confirms discarding a worktree without merging (`DELETE /api/worktrees`).
class DiscardWorktreeDialog extends ConsumerStatefulWidget {
  const DiscardWorktreeDialog({super.key, required this.worktree});

  final WorktreeInfo worktree;

  @override
  ConsumerState<DiscardWorktreeDialog> createState() =>
      _DiscardWorktreeDialogState();
}

class _DiscardWorktreeDialogState extends ConsumerState<DiscardWorktreeDialog> {
  bool _submitting = false;

  Future<void> _submit() async {
    setState(() => _submitting = true);
    final ok = await ref
        .read(worktreeControllerProvider.notifier)
        .removeWorktree(widget.worktree);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).maybePop();
    } else {
      setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final typo = context.wafaType;

    return WafaModalShell(
      icon: LucideIcons.trash2,
      title: 'Discard Worktree',
      subtitle: widget.worktree.branchLabel,
      width: 420,
      actions: [
        WafaButton(
          variant: WafaButtonVariant.secondary,
          compact: true,
          label: 'Cancel',
          onPressed:
              _submitting ? null : () => Navigator.of(context).maybePop(),
        ),
        WafaButton(
          variant: WafaButtonVariant.secondary,
          compact: true,
          icon: LucideIcons.trash2,
          label: _submitting ? 'Discarding…' : 'Discard',
          foregroundOverride: colors.statusError,
          borderColorOverride: colors.tintBorder(colors.statusError),
          onPressed: _submitting ? null : _submit,
        ),
      ],
      child: Text(
        'This removes the worktree directory without merging its branch. '
        'Unmerged commits remain in the branch until deleted.',
        style: typo.small,
      ),
    );
  }
}

class _PathRow extends StatelessWidget {
  const _PathRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: metrics.sp32 + metrics.sp20,
          child: Text(label, style: typo.micro),
        ),
        Expanded(
          child: Text(
            value,
            style: typo.codeSmall.copyWith(color: colors.textPrimary),
          ),
        ),
      ],
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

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
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: metrics.iconSm,
            color: value ? colors.accentSky : colors.textMuted,
          ),
          SizedBox(width: metrics.sp8),
          Expanded(child: Text(label, style: typo.small)),
          SizedBox(width: metrics.sp12),
          WafaButton(
            variant: WafaButtonVariant.secondary,
            compact: true,
            active: value,
            label: value ? 'On' : 'Off',
            onPressed: onChanged == null ? null : () => onChanged!(!value),
          ),
        ],
      ),
    );
  }
}
