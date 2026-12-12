import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/wafa_button.dart';
import '../../../core/widgets/wafa_empty_state.dart';
import '../../portal/presentation/portal_switcher_screen.dart';
import '../application/freelance_controller.dart';
import '../domain/upwork_job_models.dart';
import 'cover_letter_panel.dart';
import 'upwork_capture_pane.dart';
import 'job_card.dart';

/// Freelance portal (Portal 4, my-dream.md §2.2): Upwork-connected job
/// search with AI-drafted cover letters through the chat pipeline. Job
/// search surfaces the backend's honest state — never fake listings.
class FreelanceScreen extends ConsumerStatefulWidget {
  const FreelanceScreen({super.key});

  @override
  ConsumerState<FreelanceScreen> createState() => _FreelanceScreenState();
}

class _FreelanceScreenState extends ConsumerState<FreelanceScreen> {
  final TextEditingController _apiKeyController = TextEditingController();

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(freelanceControllerProvider);
    final colors = context.wafaColors;

    return Scaffold(
      backgroundColor: colors.bgBase,
      body: Column(
        children: [
          const PortalStrip(onOpenSettings: _noop),
          Expanded(
            child: switch (state) {
              FreelanceDisconnected() => _readyBody(context, ref),
              FreelanceReady() => _readyBody(context, ref),
              FreelanceSearching() => const Center(
                child: CircularProgressIndicator(),
              ),
              FreelanceConnected(
                jobs: final jobs,
                coverLetterDraft: final draft,
                aboveFloorCount: final aboveFloor,
              ) =>
                _connectedBody(context, ref, jobs, draft, aboveFloor),
              FreelanceError(message: final message) => _errorBody(
                context,
                message,
                () => ref.read(freelanceControllerProvider.notifier).disconnect(),
              ),
            },
          ),
        ],
      ),
    );
  }

  static void _noop() {}

  /// Three-path ready state (V2): Gmail alerts, browse & capture, or the
  /// optional API key — never a dead end. The capture pane opens as a
  /// pushed route so the ranked list stays underneath.
  Widget _readyBody(BuildContext context, WidgetRef ref) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(metrics.sp24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              WafaEmptyState(
                icon: LucideIcons.briefcase,
                title: 'Find your next job',
                description:
                    'No API approval needed. Pull matches from your Gmail '
                    'alerts, or browse Upwork in the pane and capture jobs '
                    'straight into the ranked pipeline.',
              ),
              SizedBox(height: metrics.sp16),
              WafaButton(
                label: 'Search my job alerts',
                icon: LucideIcons.mail,
                onPressed: () => ref
                    .read(freelanceControllerProvider.notifier)
                    .searchJobs(_stackPresetQuery()),
              ),
              SizedBox(height: metrics.sp8),
              WafaButton(
                label: 'Browse Upwork & capture jobs',
                icon: LucideIcons.globe,
                variant: WafaButtonVariant.secondary,
                onPressed: () => _openCapture(context),
              ),
              SizedBox(height: metrics.sp16),
              Text(
                'Tip: on upwork.com, create saved searches (Flutter, React '
                'Native, Next.js, Node) with Instant email alerts — matching '
                'jobs then land in "Search my job alerts" automatically.',
                style: typo.small.copyWith(color: colors.textMuted),
              ),
              SizedBox(height: metrics.sp16),
              Text(
                'Have an approved API key? Paste it (optional):',
                style: typo.small.copyWith(color: colors.textSecondary),
              ),
              SizedBox(height: metrics.sp8),
              TextField(
                controller: _apiKeyController,
                obscureText: true,
                style: typo.body.copyWith(color: colors.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Upwork API key (optional)',
                  filled: true,
                  fillColor: colors.bgElevated,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(metrics.radiusMedium),
                    borderSide: BorderSide(color: colors.borderSubtle),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(metrics.radiusMedium),
                    borderSide: BorderSide(color: colors.borderSubtle),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(metrics.radiusMedium),
                    borderSide: BorderSide(color: colors.accentSky, width: 1.5),
                  ),
                ),
              ),
              SizedBox(height: metrics.sp12),
              WafaButton(
                label: 'Connect Upwork API',
                icon: LucideIcons.link,
                variant: WafaButtonVariant.secondary,
                onPressed: () => ref
                    .read(freelanceControllerProvider.notifier)
                    .connectUpwork(_apiKeyController.text),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openCapture(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const UpworkCapturePane(),
      ),
    );
  }

  bool _belowFloorExpanded = false;

  Widget _connectedBody(
    BuildContext context,
    WidgetRef ref,
    List<UpworkJob> jobs,
    String? draft,
    int? aboveFloorCount,
  ) {
    final metrics = context.wafaMetrics;

    if (jobs.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(metrics.sp24),
          child: WafaEmptyState(
            icon: LucideIcons.search,
            title: 'No matching jobs yet',
            description: 'Run a search to surface opportunities for your stack.',
            action: WafaButton(
              label: 'Search jobs',
              icon: LucideIcons.search,
              onPressed: () => ref
                  .read(freelanceControllerProvider.notifier)
                  .searchJobs(_stackPresetQuery()),
            ),
          ),
        ),
      );
    }

    final floorCount = aboveFloorCount ?? jobs.length;
    final above = jobs.take(floorCount).toList();
    final below = jobs.skip(floorCount).toList();

    return ListView(
      padding: EdgeInsets.all(metrics.sp24),
      children: [
        for (final job in above) ...[
          JobCard(
            job: job,
            onDraft: () => ref
                .read(freelanceControllerProvider.notifier)
                .draftCoverLetter(job),
          ),
          SizedBox(height: metrics.sp12),
        ],
        if (below.isNotEmpty) ...[
          Semantics(
            button: true,
            label: _belowFloorExpanded
                ? 'Hide below-floor jobs'
                : 'Show ${below.length} jobs below your \$${kDefaultBudgetFloorUsd.toInt()} floor',
            child: InkWell(
              onTap: () =>
                  setState(() => _belowFloorExpanded = !_belowFloorExpanded),
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: metrics.sp8),
                child: Row(
                  children: [
                    Icon(
                      _belowFloorExpanded
                          ? LucideIcons.chevronDown
                          : LucideIcons.chevronRight,
                      size: metrics.iconSm,
                      color: context.wafaColors.textMuted,
                    ),
                    SizedBox(width: metrics.sp4),
                    Text(
                      'Below your \$${kDefaultBudgetFloorUsd.toInt()} floor (${below.length})',
                      style: context.wafaType.small.copyWith(
                        color: context.wafaColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_belowFloorExpanded)
            for (final job in below) ...[
              JobCard(
                job: job,
                onDraft: () => ref
                    .read(freelanceControllerProvider.notifier)
                    .draftCoverLetter(job),
              ),
              SizedBox(height: metrics.sp12),
            ],
        ],
        if (draft != null) CoverLetterPanel(draft: draft),
      ],
    );
  }

  /// Multi-stack preset (spec): Flutter + React Native + Next.js + Node.
  String _stackPresetQuery() => 'Flutter React Native Next.js Node';

  Widget _errorBody(BuildContext context, String message, VoidCallback onRetry) {
    final metrics = context.wafaMetrics;
    return Center(
      child: Padding(
        padding: EdgeInsets.all(metrics.sp24),
        child: WafaEmptyState(
          icon: LucideIcons.alertTriangle,
          title: 'Something went wrong',
          description: message,
          action: WafaButton(label: 'Try again', onPressed: onRetry),
        ),
      ),
    );
  }
}
