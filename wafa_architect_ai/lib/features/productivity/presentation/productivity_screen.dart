import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../sessions/application/sessions_controller.dart';
import '../../shell/application/layout_controller.dart';
import '../../shell/presentation/settings_screen.dart';
import '../../portal/presentation/portal_switcher_screen.dart';
import '../application/productivity_controller.dart';
import '../domain/google_workspace_models.dart';
import 'calendar_workspace_section.dart';
import 'drive_workspace_section.dart';
import 'important_mail_hero.dart';
import 'mail_workspace_section.dart';
import 'portal_chat_pane.dart';

/// Personal Productivity portal (Portal 1, my-dream.md §2.2).
///
/// Brief-first layout: a morning brief (stat cards + important-mail hero)
/// on top, one workspace tab (Mail / Calendar / Drive) below, and the
/// assistant chat pinned on the right (slide-over drawer on narrow
/// windows). Connection management lives in Settings > Google Workspace;
/// this screen keeps only a Refresh action.
class ProductivityScreen extends ConsumerStatefulWidget {
  const ProductivityScreen({super.key});

  @override
  ConsumerState<ProductivityScreen> createState() => _ProductivityScreenState();
}

enum _WorkspaceTab { mail, calendar, drive }

class _ProductivityScreenState extends ConsumerState<ProductivityScreen> {
  _WorkspaceTab _tab = _WorkspaceTab.mail;
  bool _settingsOpen = false;
  bool _chatDrawerOpen = false;
  String? _approvalMailId;
  String? _approvalBody;

  void _openGoogleSettings() => setState(() => _settingsOpen = true);

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(productivityControllerProvider);
    final colors = context.wafaColors;

    return Scaffold(
      backgroundColor: colors.bgBase,
      body: Stack(
        children: [
          Column(
            children: [
              PortalStrip(onOpenSettings: _openGoogleSettings),
              Expanded(
                child: switch (state) {
                  ProductivityDisconnected() => _disconnectedBody(context),
                  ProductivityConnecting() => _connectingBody(context),
                  ProductivityConnected(
                    digest: final digest,
                    triage: final triage,
                  ) =>
                    _connectedBody(context, digest, triage),
                  ProductivityError(message: final message) => _errorBody(
                    context,
                    message,
                  ),
                },
              ),
            ],
          ),
          if (_settingsOpen)
            SettingsScreen(
              onClose: () => setState(() => _settingsOpen = false),
              initialCategory: SettingsCategory.googleWorkspace,
            ),
        ],
      ),
    );
  }

  // ── Disconnected / connecting / error ────────────────────────────────

  Widget _disconnectedBody(BuildContext context) {
    return Center(
      child: WafaEmptyState(
        icon: LucideIcons.mail,
        title: 'Google Workspace not connected',
        description:
            'Connect Gmail, Calendar and Drive in Settings — paste your '
            'OAuth Client ID and Secret once, then sign in with Google.',
        action: WafaButton(
          label: 'Open Settings to connect',
          icon: LucideIcons.settings,
          semanticLabel: 'Open Settings to connect Google Workspace',
          onPressed: _openGoogleSettings,
        ),
      ),
    );
  }

  Widget _connectingBody(BuildContext context) {
    final metrics = context.wafaMetrics;
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: metrics.sp24 * 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WafaSkeletonLine(height: metrics.sp24),
            SizedBox(height: metrics.sp12),
            WafaSkeletonLine(width: metrics.sp24 * 10),
            SizedBox(height: metrics.sp24),
            WafaSkeletonLine(height: metrics.sp32 * 2),
            SizedBox(height: metrics.sp12),
            WafaSkeletonLine(height: metrics.sp32 * 2),
          ],
        ),
      ),
    );
  }

  Widget _errorBody(BuildContext context, String message) {
    final metrics = context.wafaMetrics;
    return Center(
      child: Padding(
        padding: EdgeInsets.all(metrics.sp24),
        child: WafaEmptyState(
          icon: LucideIcons.alertTriangle,
          title: 'Could not load your digest',
          description: message,
          action: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              WafaButton(
                label: 'Retry',
                icon: LucideIcons.refreshCw,
                onPressed: () => ref
                    .read(productivityControllerProvider.notifier)
                    .refreshDigest(),
              ),
              SizedBox(width: metrics.sp8),
              WafaButton(
                label: 'Open Settings',
                variant: WafaButtonVariant.secondary,
                onPressed: _openGoogleSettings,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Connected body ───────────────────────────────────────────────────

  Widget _connectedBody(
    BuildContext context,
    DailyDigest digest,
    InboxTriage? triage,
  ) {
    final metrics = context.wafaMetrics;
    final chat = PortalChatPane(digest: digest, triage: triage);

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 1100;
        final main = _mainColumn(context, digest, triage, showFab: !wide);

        if (wide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: main),
              SizedBox(width: metrics.sp16),
              SizedBox(width: metrics.sp24 * 17, child: chat),
              SizedBox(width: metrics.sp16),
            ],
          );
        }

        return Stack(
          children: [main, if (_chatDrawerOpen) _chatDrawer(context, chat)],
        );
      },
    );
  }

  Widget _mainColumn(
    BuildContext context,
    DailyDigest digest,
    InboxTriage? triage, {
    required bool showFab,
  }) {
    final metrics = context.wafaMetrics;

    return Stack(
      children: [
        ListView(
          padding: EdgeInsets.all(metrics.sp24),
          children: [
            _briefHeader(context, digest, triage),
            SizedBox(height: metrics.sp16),
            _statCards(context, digest, triage),
            SizedBox(height: metrics.sp16),
            ImportantMailHero(
              triage: triage,
              approvalMailId: _approvalMailId,
              approvalBody: _approvalBody,
              onDraft: (mail) => _draftAndApprove(context, mail),
              onConfirmApproval:
                  ({required to, required subject, required body}) => ref
                      .read(productivityControllerProvider.notifier)
                      .sendApprovedReply(to: to, subject: subject, body: body),
              onRejectApproval: () => setState(() {
                _approvalMailId = null;
                _approvalBody = null;
              }),
            ),
            SizedBox(height: metrics.sp16),
            _workspaceTabs(context),
            SizedBox(height: metrics.sp12),
            switch (_tab) {
              _WorkspaceTab.mail => const MailWorkspaceSection(),
              _WorkspaceTab.calendar => const CalendarWorkspaceSection(),
              _WorkspaceTab.drive => const DriveWorkspaceSection(),
            },
            SizedBox(height: metrics.sp24),
          ],
        ),
        if (showFab)
          Positioned(
            right: metrics.sp16,
            bottom: metrics.sp16,
            child: WafaButton(
              label: 'Ask assistant',
              icon: LucideIcons.messageCircle,
              semanticLabel: 'Open assistant chat',
              onPressed: () => setState(() => _chatDrawerOpen = true),
            ),
          ),
      ],
    );
  }

  Widget _briefHeader(
    BuildContext context,
    DailyDigest digest,
    InboxTriage? triage,
  ) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final importantCount = triage?.important.length ?? 0;
    final nextEvent = digest.upcomingEvents.isNotEmpty
        ? digest.upcomingEvents.first
        : null;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _greeting(),
                style: typo.heading.copyWith(color: colors.textPrimary),
              ),
              SizedBox(height: metrics.sp4),
              Text(
                [
                  if (importantCount > 0)
                    '$importantCount important mail waiting',
                  if (nextEvent != null) 'Next: $nextEvent',
                  if (importantCount == 0 && nextEvent == null)
                    'Nothing urgent — clear runway today',
                ].join(' · '),
                style: typo.body.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
        ),
        SizedBox(width: metrics.sp12),
        WafaButton(
          variant: WafaButtonVariant.secondary,
          compact: true,
          icon: LucideIcons.refreshCw,
          label: 'Refresh',
          tooltip: 'Refresh digest',
          semanticLabel: 'Refresh digest',
          onPressed: () =>
              ref.read(productivityControllerProvider.notifier).refreshDigest(),
        ),
      ],
    );
  }

  Widget _statCards(
    BuildContext context,
    DailyDigest digest,
    InboxTriage? triage,
  ) {
    final metrics = context.wafaMetrics;
    final nextEvent = digest.upcomingEvents.isNotEmpty
        ? digest.upcomingEvents.first
        : null;

    return Row(
      children: [
        Expanded(
          child: BriefStatCard(
            icon: LucideIcons.mail,
            label: 'UNREAD EMAIL',
            value: '${digest.unreadEmailCount}',
            detail: 'in your inbox',
            onTap: () => setState(() => _tab = _WorkspaceTab.mail),
          ),
        ),
        SizedBox(width: metrics.sp12),
        Expanded(
          child: BriefStatCard(
            icon: LucideIcons.mailCheck,
            label: 'IMPORTANT MAIL',
            value: triage == null ? '—' : '${triage.important.length}',
            detail: triage == null
                ? 'checking your rules…'
                : '${triage.other.length} other unread',
            onTap: () => setState(() => _tab = _WorkspaceTab.mail),
          ),
        ),
        SizedBox(width: metrics.sp12),
        Expanded(
          child: BriefStatCard(
            icon: LucideIcons.clock,
            label: 'NEXT EVENT',
            value: nextEvent ?? '—',
            detail: nextEvent == null ? 'nothing scheduled' : 'coming up',
            onTap: () => setState(() => _tab = _WorkspaceTab.calendar),
          ),
        ),
      ],
    );
  }

  Widget _workspaceTabs(BuildContext context) {
    final metrics = context.wafaMetrics;

    Widget tab(_WorkspaceTab value, String label, IconData icon) {
      final selected = _tab == value;
      return Expanded(
        child: WafaChip(
          label: label,
          tone: selected ? WafaChipTone.sky : WafaChipTone.neutral,
          onTap: () => setState(() => _tab = value),
        ),
      );
    }

    return Row(
      children: [
        tab(_WorkspaceTab.mail, 'Mail', LucideIcons.mail),
        SizedBox(width: metrics.sp8),
        tab(_WorkspaceTab.calendar, 'Calendar', LucideIcons.calendar),
        SizedBox(width: metrics.sp8),
        tab(_WorkspaceTab.drive, 'Drive', LucideIcons.folderOpen),
      ],
    );
  }

  Widget _chatDrawer(BuildContext context, Widget chat) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            setState(() => _chatDrawerOpen = false),
      },
      child: Focus(
        autofocus: true,
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: () => setState(() => _chatDrawerOpen = false),
                child: ColoredBox(
                  color: colors.textPrimary.withValues(alpha: 0.28),
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: EdgeInsets.all(metrics.sp16),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: metrics.sp24 * 17),
                  child: chat,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Drafts via the chat pipeline, polls the streamed reply back from
  /// sessions state, then opens the confirm-before-send card. Bounded
  /// (60s) so the portal never spins forever; on timeout the user is told
  /// where the draft landed instead of being left hanging.
  Future<void> _draftAndApprove(BuildContext context, TriagedMail mail) async {
    // Drafts stream into the embedded portal chat session.
    final send = PortalChatPane.sendExternal;
    if (send == null) {
      ref
          .read(toastControllerProvider.notifier)
          .push(
            'Assistant is still loading — try again in a moment',
            WafaToastTone.error,
          );
      return;
    }
    await ref.read(productivityControllerProvider.notifier).draftReply(mail);

    String? draft;
    for (var attempt = 0; attempt < 60 && draft == null; attempt++) {
      await Future<void>.delayed(const Duration(seconds: 1));
      if (!mounted) return;
      final session = ref
          .read(sessionsControllerProvider)
          .sessions
          .where((s) => s.workspaceId == 'portal-productivity')
          .firstOrNull;
      final messages = session?.messages ?? const [];
      for (final m in messages.reversed) {
        if (m.role.name == 'assistant' &&
            !m.isStreaming &&
            m.content.trim().isNotEmpty) {
          draft = m.content.trim();
          break;
        }
      }
    }

    if (!mounted) return;
    if (draft == null) {
      ref
          .read(toastControllerProvider.notifier)
          .push(
            'Draft is still streaming in chat — check the Client portal chat',
            WafaToastTone.info,
          );
      return;
    }
    setState(() {
      _approvalMailId = mail.id;
      _approvalBody = draft;
    });
  }
}
