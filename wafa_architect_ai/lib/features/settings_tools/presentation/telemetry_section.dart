import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/utils/posix_path.dart';
import '../../../core/widgets/widgets.dart';
import '../application/telemetry_controller.dart';

/// Token & Cost Telemetry settings pane: totals, per-model / per-project
/// breakdowns, and recent usage logs from `GET /api/analytics/usage`.
class TelemetrySection extends ConsumerWidget {
  const TelemetrySection({super.key});

  String _fmtCost(double value) => '\$${value.toStringAsFixed(4)}';

  String _fmtNum(int value) {
    final text = value.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < text.length; i++) {
      if (i > 0 && (text.length - i) % 3 == 0) buffer.write(',');
      buffer.write(text[i]);
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final state = ref.watch(telemetryControllerProvider);
    final notifier = ref.read(telemetryControllerProvider.notifier);
    final usage = state.usage;
    final totals = usage.totals;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Usage & cost',
                style: typo.sectionLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (state.isLoading && !state.hasLoaded)
              Text('Loading…', style: typo.micro)
            else if (state.isOffline)
              Text('offline', style: typo.micro),
            SizedBox(width: metrics.sp8),
            WafaButton(
              variant: WafaButtonVariant.icon,
              compact: true,
              icon: LucideIcons.refreshCw,
              tooltip: 'Refresh telemetry',
              semanticLabel: 'Refresh telemetry',
              onPressed: state.isBusy ? null : notifier.load,
            ),
            WafaButton(
              variant: WafaButtonVariant.secondary,
              compact: true,
              icon: LucideIcons.trash2,
              label: 'Reset',
              foregroundOverride: colors.statusError,
              borderColorOverride: colors.tintBorder(colors.statusError),
              onPressed: state.isBusy ? null : notifier.reset,
            ),
          ],
        ),
        SizedBox(height: metrics.sp12),
        if (state.isLoading && !state.hasLoaded)
          const Row(
            children: [Text('Loading usage analytics…')],
          )
        else if (usage.isEmpty)
          WafaEmptyState(
            compact: true,
            icon: LucideIcons.activity,
            title: 'No usage recorded',
            description:
                'Token and cost counters are empty. Send a prompt to populate '
                'this dashboard.',
          )
        else ...[
          Wrap(
            spacing: metrics.sp8,
            runSpacing: metrics.sp8,
            children: [
              _MetricCard(
                label: 'Total tokens',
                value: _fmtNum(totals.totalTokens),
              ),
              _MetricCard(
                label: 'Estimated cost',
                value: _fmtCost(totals.estimatedCostUsd),
              ),
              _MetricCard(label: 'Calls', value: _fmtNum(totals.callCount)),
              _MetricCard(
                label: 'Input / output',
                value: '${_fmtNum(totals.inputTokens)} / ${_fmtNum(totals.outputTokens)}',
              ),
            ],
          ),
          SizedBox(height: metrics.sp20),
          Text('By model', style: typo.sectionLabel),
          SizedBox(height: metrics.sp8),
          for (final model in usage.byModel)
            _UsageRow(
              title: model.modelName.isEmpty ? model.modelId : model.modelName,
              subtitle: model.modelId,
              trailing:
                  '${_fmtNum(model.totalTokens)} tok · ${_fmtCost(model.estimatedCostUsd)} · ${model.calls} calls',
            ),
          SizedBox(height: metrics.sp16),
          Text('By project', style: typo.sectionLabel),
          SizedBox(height: metrics.sp8),
          for (final project in usage.byProject)
            _UsageRow(
              title: truncatePosixPath(project.projectPath),
              subtitle: project.projectPath,
              trailing:
                  '${_fmtNum(project.totalTokens)} tok · ${_fmtCost(project.estimatedCostUsd)}',
            ),
          SizedBox(height: metrics.sp16),
          Text('Recent calls', style: typo.sectionLabel),
          SizedBox(height: metrics.sp8),
          if (usage.recentLogs.isEmpty)
            Text('No recent calls.', style: typo.small)
          else
            for (final log in usage.recentLogs.take(10))
              _UsageRow(
                title: log.role.isEmpty ? 'assistant' : log.role,
                subtitle: [
                  if (log.modelName.isNotEmpty) log.modelName else if (log.modelId.isNotEmpty) log.modelId,
                  if (log.createdAt != null && log.createdAt!.isNotEmpty) log.createdAt!,
                ].join(' · '),
                trailing:
                    '${_fmtNum(log.inputTokens + log.outputTokens)} tok · ${_fmtCost(log.estimatedCostUsd)}',
              ),
        ],
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Container(
      width: metrics.sp32 * 5 + metrics.sp16,
      padding: EdgeInsets.all(metrics.sp12),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(metrics.radiusSmall),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: typo.micro),
          SizedBox(height: metrics.sp4),
          Text(
            value,
            style: typo.bodyMedium.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _UsageRow extends StatelessWidget {
  const _UsageRow({
    required this.title,
    required this.subtitle,
    required this.trailing,
  });

  final String title;
  final String subtitle;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Container(
      margin: EdgeInsets.only(bottom: metrics.sp4 + metrics.sp4 / 2),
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
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: typo.small.copyWith(color: colors.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    style: typo.micro,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          SizedBox(width: metrics.sp8),
          Text(
            trailing,
            style: typo.micro.copyWith(
              color: colors.textSecondary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
