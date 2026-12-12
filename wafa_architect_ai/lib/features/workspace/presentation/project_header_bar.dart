import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/utils/posix_path.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/workspace_models.dart';

/// Project header strip below the title bar: native folder picker trigger,
/// truncated POSIX path pill with one-click copy, and detected backend chips.
class ProjectHeaderBar extends StatelessWidget {
  const ProjectHeaderBar({
    super.key,
    required this.activeProjectPath,
    this.backendInfo,
    this.isLoading = false,
    required this.onSelectFolder,
    required this.onCopyPath,
    this.onRefresh,
    this.worktreePill,
    this.sprintQueuePill,
    this.onAutoPlan,
    this.onOpenOrchestrator,
  });

  final String? activeProjectPath;
  final ProjectBackendInfo? backendInfo;
  final bool isLoading;
  final VoidCallback onSelectFolder;
  final VoidCallback onCopyPath;
  final VoidCallback? onRefresh;

  /// Optional trailing widget slot (e.g. the active worktrees pill).
  final Widget? worktreePill;

  /// Optional trailing widget slot (e.g. the Agile sprint queue pill).
  final Widget? sprintQueuePill;

  /// Opens the "Auto-Plan Project" (/plan) flow.
  final VoidCallback? onAutoPlan;

  /// Opens the Visual Wave & Handoff Inspector.
  final VoidCallback? onOpenOrchestrator;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    final path = activeProjectPath?.trim() ?? '';
    final hasPath = path.isNotEmpty;
    final backends = backendInfo?.detectedBackends ?? const <DetectedBackend>[];

    return Container(
      height: metrics.sp32 + metrics.sp8,
      padding: EdgeInsets.symmetric(horizontal: metrics.sp12),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        border: Border(
          bottom: BorderSide(
            color: colors.borderSubtle,
            width: metrics.borderWidth,
          ),
        ),
      ),
      child: Row(
        children: [
          WafaButton(
            variant: WafaButtonVariant.secondary,
            compact: true,
            icon: LucideIcons.folderOpen,
            label: 'Select Project Folder',
            tooltip: 'Select an absolute project folder (NSOpenPanel)',
            semanticLabel: 'Select Project Folder',
            onPressed: isLoading ? null : onSelectFolder,
          ),
          SizedBox(width: metrics.sp12),
          Expanded(
            child: hasPath
                ? _ProjectPathPill(
                    path: path,
                    onCopy: onCopyPath,
                  )
                : Text(
                    'No project selected — choose a folder to begin.',
                    style: typo.small.copyWith(color: colors.textMuted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
          ),
          if (backends.isNotEmpty) ...[
            SizedBox(width: metrics.sp12),
            Flexible(
              child: Wrap(
                spacing: metrics.sp4 + metrics.sp4 / 2,
                runSpacing: metrics.sp4,
                alignment: WrapAlignment.end,
                children: [
                  for (final backend in backends)
                    WafaChip(
                      label: backend.label,
                      tone: backend.hasLiveReadAccess
                          ? WafaChipTone.sky
                          : WafaChipTone.neutral,
                    ),
                ],
              ),
            ),
          ] else if (hasPath && isLoading) ...[
            SizedBox(width: metrics.sp12),
            Text('Detecting backend…', style: typo.micro),
          ],
          if (worktreePill != null && hasPath) ...[
            SizedBox(width: metrics.sp12),
            worktreePill!,
          ],
          if (sprintQueuePill != null && hasPath) ...[
            SizedBox(width: metrics.sp8),
            sprintQueuePill!,
          ],
          if (onAutoPlan != null) ...[
            SizedBox(width: metrics.sp8),
            WafaButton(
              variant: WafaButtonVariant.secondary,
              compact: true,
              icon: LucideIcons.sparkles,
              label: 'Auto-Plan',
              tooltip: 'Auto-Plan Project (/plan)',
              semanticLabel: 'Auto-Plan project',
              onPressed: hasPath ? onAutoPlan : null,
            ),
          ],
          if (onOpenOrchestrator != null) ...[
            SizedBox(width: metrics.sp8),
            WafaButton(
              variant: WafaButtonVariant.icon,
              compact: true,
              icon: LucideIcons.network,
              tooltip: 'Wave & Handoff Inspector',
              semanticLabel: 'Open wave and handoff inspector',
              onPressed: hasPath ? onOpenOrchestrator : null,
            ),
          ],
          if (onRefresh != null) ...[
            SizedBox(width: metrics.sp8),
            WafaButton(
              variant: WafaButtonVariant.icon,
              compact: true,
              icon: LucideIcons.refreshCw,
              tooltip: 'Refresh project tree',
              semanticLabel: 'Refresh project tree',
              onPressed: hasPath ? onRefresh : null,
            ),
          ],
        ],
      ),
    );
  }
}

class _ProjectPathPill extends StatelessWidget {
  const _ProjectPathPill({required this.path, required this.onCopy});

  final String path;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Tooltip(
      message: 'Click to copy absolute path',
      child: InkWell(
        onTap: onCopy,
        borderRadius: BorderRadius.circular(metrics.radiusSmall),
        child: Container(
          height: metrics.compactHeight,
          padding: EdgeInsets.symmetric(
            horizontal: metrics.sp8 + metrics.sp4 / 2,
          ),
          decoration: BoxDecoration(
            color: colors.bgElevated,
            borderRadius: BorderRadius.circular(metrics.radiusSmall),
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Row(
            children: [
              Icon(
                LucideIcons.folderClosed,
                size: metrics.iconSm,
                color: colors.accentSky,
              ),
              SizedBox(width: metrics.sp4 + metrics.sp4 / 2),
              Expanded(
                child: Text(
                  truncatePosixPath(path),
                  style: typo.codeSmall.copyWith(color: colors.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              SizedBox(width: metrics.sp4 + metrics.sp4 / 2),
              Icon(
                LucideIcons.copy,
                size: metrics.sp12,
                color: colors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}