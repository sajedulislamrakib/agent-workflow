import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../application/productivity_controller.dart';
import '../domain/google_workspace_models.dart';
import 'triage_rules_editor.dart';

/// Google Workspace connection settings: status, OAuth credentials,
/// full-access upgrade, important-mail rules, and disconnect.
///
/// Owns the Client ID / Secret entry form (moved out of the productivity
/// portal). The secret is stored server-side with 0600 permissions,
/// never logged, and never sent anywhere except the local engine.
class GoogleWorkspaceSettingsSection extends ConsumerStatefulWidget {
  const GoogleWorkspaceSettingsSection({super.key});

  @override
  ConsumerState<GoogleWorkspaceSettingsSection> createState() =>
      _GoogleWorkspaceSettingsSectionState();
}

class _GoogleWorkspaceSettingsSectionState
    extends ConsumerState<GoogleWorkspaceSettingsSection> {
  final TextEditingController _clientIdController = TextEditingController();
  final TextEditingController _clientSecretController = TextEditingController();
  bool _showSecret = false;

  @override
  void dispose() {
    _clientIdController.dispose();
    _clientSecretController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final state = ref.watch(productivityControllerProvider);
    final notifier = ref.read(productivityControllerProvider.notifier);
    final connected = state is ProductivityConnected;
    final connecting = state is ProductivityConnecting;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('GOOGLE WORKSPACE', style: typo.sectionLabel),
        SizedBox(height: metrics.sp8),
        _statusCard(context, state),
        SizedBox(height: metrics.sp24),
        Text('CONNECT GMAIL, CALENDAR AND DRIVE', style: typo.sectionLabel),
        SizedBox(height: metrics.sp8),
        Text(
          'Paste your Desktop-app OAuth Client ID and Secret from Google '
          'Cloud Console — no .env editing needed. The secret is stored '
          'locally (0600) and never logged.',
          style: typo.small.copyWith(color: colors.textSecondary),
        ),
        SizedBox(height: metrics.sp12),
        WafaLabeledField(
          label: 'Client ID',
          controller: _clientIdController,
          hintText: 'xxxx.apps.googleusercontent.com',
          enabled: !connecting,
        ),
        SizedBox(height: metrics.sp12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: WafaLabeledField(
                label: 'Client Secret',
                controller: _clientSecretController,
                hintText: 'GOCSPX-...',
                obscureText: !_showSecret,
                enabled: !connecting,
              ),
            ),
            SizedBox(width: metrics.sp8),
            WafaButton(
              variant: WafaButtonVariant.icon,
              icon: _showSecret ? LucideIcons.eyeOff : LucideIcons.eye,
              tooltip: _showSecret ? 'Hide secret' : 'Show secret',
              semanticLabel: _showSecret
                  ? 'Hide client secret'
                  : 'Show client secret',
              onPressed: () => setState(() => _showSecret = !_showSecret),
            ),
          ],
        ),
        SizedBox(height: metrics.sp16),
        Align(
          alignment: Alignment.centerLeft,
          child: WafaButton(
            label: connecting ? 'Connecting…' : 'Connect Google Workspace',
            icon: LucideIcons.link,
            semanticLabel: 'Connect Google Workspace',
            onPressed: connecting
                ? null
                : () => notifier.saveCredentialsAndConnect(
                    clientId: _clientIdController.text,
                    clientSecret: _clientSecretController.text,
                  ),
          ),
        ),
        SizedBox(height: metrics.sp24),
        Text('ACCESS AND RULES', style: typo.sectionLabel),
        SizedBox(height: metrics.sp8),
        Text(
          'Full access lets you send mail, create and edit events, and '
          'manage Drive files. Important-mail rules decide which unread '
          'mail appears in the hero card.',
          style: typo.small.copyWith(color: colors.textSecondary),
        ),
        SizedBox(height: metrics.sp12),
        Wrap(
          spacing: metrics.sp8,
          runSpacing: metrics.sp8,
          children: [
            WafaButton(
              label: 'Upgrade permissions',
              icon: LucideIcons.shieldCheck,
              variant: WafaButtonVariant.secondary,
              semanticLabel: 'Upgrade Google permissions to full access',
              onPressed: connecting
                  ? null
                  : () => notifier.upgradeToFullAccess(),
            ),
            WafaButton(
              label: 'Important-mail rules',
              icon: LucideIcons.slidersHorizontal,
              variant: WafaButtonVariant.secondary,
              semanticLabel: 'Edit important-mail rules',
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => const TriageRulesEditor(),
              ),
            ),
          ],
        ),
        if (connected) ...[
          SizedBox(height: metrics.sp24),
          Text('DANGER ZONE', style: typo.sectionLabel),
          SizedBox(height: metrics.sp8),
          Align(
            alignment: Alignment.centerLeft,
            child: WafaButton(
              label: 'Disconnect Google Workspace',
              icon: LucideIcons.logOut,
              variant: WafaButtonVariant.secondary,
              foregroundOverride: colors.statusError,
              semanticLabel: 'Disconnect Google Workspace',
              onPressed: () => notifier.disconnect(),
            ),
          ),
        ],
      ],
    );
  }

  Widget _statusCard(BuildContext context, ProductivityState state) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    final (icon, title, detail, accent) = switch (state) {
      ProductivityConnected() => (
        LucideIcons.checkCircle2,
        'Connected',
        'Gmail, Calendar and Drive are linked. Your digest refreshes from the local engine.',
        colors.accentSky,
      ),
      ProductivityConnecting() => (
        LucideIcons.loaderCircle,
        'Connecting…',
        'Complete the sign-in in your browser. This window stays out of the way.',
        colors.textSecondary,
      ),
      ProductivityError(message: final message) => (
        LucideIcons.alertTriangle,
        'Connection problem',
        message,
        colors.statusError,
      ),
      ProductivityDisconnected() => (
        LucideIcons.cloudOff,
        'Not connected',
        'Connect once below. Mail, calendar and files stay on Google until you do.',
        colors.textSecondary,
      ),
    };

    return Container(
      padding: EdgeInsets.all(metrics.sp16),
      decoration: BoxDecoration(
        color: colors.bgElevated,
        borderRadius: BorderRadius.circular(metrics.radiusMedium),
        border: Border.all(color: colors.tintBorder(accent)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: metrics.iconMd, color: accent),
          SizedBox(width: metrics.sp12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: typo.bodyMedium.copyWith(color: colors.textPrimary),
                ),
                SizedBox(height: metrics.sp4),
                Text(
                  detail,
                  style: typo.small.copyWith(color: colors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
