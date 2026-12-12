import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../application/mcp_controller.dart';
import '../domain/mcp_models.dart';
import 'mcp_add_server_form.dart';

/// "MCP Servers" settings section: server cards with enable/disable, test
/// connection, delete, and a "+ Add MCP Server" form.
class McpServersSection extends ConsumerWidget {
  const McpServersSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final state = ref.watch(mcpControllerProvider);

    final status = state.isLoading && !state.hasLoaded
        ? 'Syncing…'
        : '${state.servers.length} servers${state.isOffline ? ' · offline' : ''}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'MCP servers',
                style: typo.sectionLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(status, style: typo.micro.copyWith(color: colors.textMuted)),
            SizedBox(width: metrics.sp8),
            WafaButton(
              variant: WafaButtonVariant.secondary,
              compact: true,
              icon: LucideIcons.plus,
              label: 'Add MCP Server',
              onPressed: state.isBusy
                  ? null
                  : () => showDialog<void>(
                        context: context,
                        builder: (_) => const McpAddServerDialog(),
                      ),
            ),
          ],
        ),
        SizedBox(height: metrics.sp8),
        if (state.servers.isEmpty)
          WafaEmptyState(
            compact: true,
            icon: LucideIcons.graphHub,
            title: 'No MCP servers',
            description:
                'Add a stdio or remote MCP server to extend the agent with '
                'live tools.',
          )
        else
          for (final server in state.servers) ...[
            _McpServerCard(server: server, state: state),
            SizedBox(height: metrics.sp8),
          ],
      ],
    );
  }
}

class _McpServerCard extends ConsumerWidget {
  const _McpServerCard({required this.server, required this.state});

  final McpServer server;
  final McpState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final notifier = ref.read(mcpControllerProvider.notifier);
    final testing = state.testingId == server.id;
    final lastTest =
        state.lastTest?.serverId == server.id ? state.lastTest : null;

    return Container(
      padding: EdgeInsets.all(metrics.sp12),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(metrics.radiusMedium),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                LucideIcons.graphHub,
                size: metrics.iconMd,
                color: server.enabled ? colors.accentSky : colors.textMuted,
              ),
              SizedBox(width: metrics.sp8),
              Expanded(
                child: Text(
                  server.label,
                  style: typo.uiLabel.copyWith(color: colors.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              SizedBox(width: metrics.sp8),
              WafaChip(
                label: server.transport.label,
                tone: server.transport.isRemote
                    ? WafaChipTone.sky
                    : WafaChipTone.neutral,
              ),
              if (server.matchedForProject) ...[
                SizedBox(width: metrics.sp4 + metrics.sp4 / 2),
                const WafaChip(label: 'matched', tone: WafaChipTone.success),
              ],
            ],
          ),
          SizedBox(height: metrics.sp4 + metrics.sp4 / 2),
          Text(
            server.endpointPreview.isEmpty ? server.id : server.endpointPreview,
            style: typo.codeSmall.copyWith(color: colors.textMuted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: metrics.sp8),
          Wrap(
            spacing: metrics.sp8,
            runSpacing: metrics.sp8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final mode in McpActivationMode.values)
                WafaChip(
                  label: mode.label,
                  tone: server.activationMode == mode
                      ? WafaChipTone.sky
                      : WafaChipTone.neutral,
                  onTap: () =>
                      notifier.setEnabled(server, activationMode: mode),
                ),
            ],
          ),
          SizedBox(height: metrics.sp8),
          Row(
            children: [
              WafaButton(
                variant: WafaButtonVariant.secondary,
                compact: true,
                active: server.enabled,
                label: server.enabled ? 'Enabled' : 'Disabled',
                icon: server.enabled ? LucideIcons.check : LucideIcons.x,
                onPressed: state.isBusy
                    ? null
                    : () => notifier.setEnabled(server, enabled: !server.enabled),
              ),
              SizedBox(width: metrics.sp8),
              WafaButton(
                variant: WafaButtonVariant.secondary,
                compact: true,
                icon: LucideIcons.plug,
                label: testing ? 'Testing…' : 'Test Connection',
                onPressed: testing || state.isBusy
                    ? null
                    : () => notifier.testConnection(server),
              ),
              const Spacer(),
              if (lastTest != null) ...[
                Icon(
                  lastTest.ok ? LucideIcons.checkCircle2 : LucideIcons.alertCircle,
                  size: metrics.iconSm,
                  color: lastTest.ok
                      ? colors.statusSuccess
                      : colors.statusError,
                ),
                SizedBox(width: metrics.sp4),
                Text(
                  '${lastTest.toolsCount} tools',
                  style: typo.micro.copyWith(color: colors.textMuted),
                ),
                SizedBox(width: metrics.sp8),
              ],
              WafaButton(
                variant: WafaButtonVariant.icon,
                compact: true,
                icon: LucideIcons.trash2,
                tooltip: 'Delete server',
                semanticLabel: 'Delete ${server.label}',
                foregroundOverride: colors.statusError,
                onPressed: state.isBusy
                    ? null
                    : () => notifier.removeServer(server),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
