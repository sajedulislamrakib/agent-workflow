import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/wafa_chip.dart';
import '../../../core/widgets/wafa_empty_state.dart';
import '../../../core/widgets/wafa_toast.dart';
import '../../shell/application/layout_controller.dart';
import '../../workspace/application/workspace_controller.dart';
import '../application/portfolio_controller.dart';
import '../domain/portfolio_models.dart';

/// Category-filtered portfolio project cards for the Client
/// (`category: Client`) and Production (`category: Company`) portals.
class PortfolioCardsView extends ConsumerStatefulWidget {
  const PortfolioCardsView({super.key, required this.category});

  /// Backend portfolio category this view surfaces.
  final String category;

  @override
  ConsumerState<PortfolioCardsView> createState() => _PortfolioCardsViewState();
}

class _PortfolioCardsViewState extends ConsumerState<PortfolioCardsView> {
  @override
  void initState() {
    super.initState();
    // Defer: provider mutation during initState/build is an error.
    Future.microtask(
      () => ref.read(portfolioControllerProvider.notifier).load(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(portfolioControllerProvider);
    final metrics = context.wafaMetrics;

    if (state.isLoading && state.projects.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    final filtered = state.projectsIn(widget.category);
    if (filtered.isEmpty) {
      // Scrollable so the empty state never overflows its height-capped strip.
      return SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(metrics.sp24),
          child: WafaEmptyState(
            icon: LucideIcons.folderOpen,
            title: 'No ${widget.category} projects yet',
            description:
                'Projects registered under the ${widget.category} category '
                'will appear here.',
          ),
        ),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.all(metrics.sp16),
      itemCount: filtered.length,
      itemBuilder: (context, index) =>
          _projectCard(context, ref, filtered[index]),
    );
  }

  Widget _projectCard(BuildContext context, WidgetRef ref, PortfolioProject project) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Padding(
      padding: EdgeInsets.only(bottom: metrics.sp12),
      child: Container(
        padding: EdgeInsets.all(metrics.sp16),
        decoration: BoxDecoration(
          color: colors.bgElevated,
          borderRadius: BorderRadius.circular(metrics.radiusMedium),
          border: Border.all(color: colors.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    project.name,
                    style: typo.bodyMedium.copyWith(color: colors.textPrimary),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (project.stack != null)
                  WafaChip(label: project.stack!),
              ],
            ),
            if (project.description != null) ...[
              SizedBox(height: metrics.sp4),
              Text(
                project.description!,
                style: typo.small.copyWith(color: colors.textSecondary),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            SizedBox(height: metrics.sp8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    project.path,
                    style: typo.micro.copyWith(color: colors.textSecondary),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Copy project path',
                  child: IconButton(
                    icon: Icon(LucideIcons.copy, size: 14, color: colors.textSecondary),
                    tooltip: 'Copy path',
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: project.path));
                      if (!mounted) return;
                      ref.read(toastControllerProvider.notifier).push(
                        'Path copied',
                        WafaToastTone.success,
                      );
                    },
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Open project',
                  child: IconButton(
                    icon: Icon(LucideIcons.arrowRight, size: 14, color: colors.textSecondary),
                    tooltip: 'Open & run agent',
                    onPressed: () => unawaited(
                      ref.read(workspaceControllerProvider.notifier).openProjectAtPath(
                        project.path,
                        sessionId: '',
                      ),
                    ),
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Remove from hub',
                  child: IconButton(
                    icon: Icon(LucideIcons.trash2, size: 14, color: colors.statusError),
                    tooltip: 'Remove from hub',
                    onPressed: () => unawaited(
                      ref.read(portfolioControllerProvider.notifier).removeProject(project.id),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
