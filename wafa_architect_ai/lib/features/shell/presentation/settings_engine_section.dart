import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../engine/application/engine_supervisor_controller.dart';
import '../../engine/domain/engine_supervisor.dart';
import '../application/layout_controller.dart';

/// "Engine supervision" panel: live supervisor state, Start/Stop controls,
/// the persisted auto-start preference, and the engine log tail.
class SettingsEngineSection extends ConsumerStatefulWidget {
  const SettingsEngineSection({super.key});

  @override
  ConsumerState<SettingsEngineSection> createState() =>
      _SettingsEngineSectionState();
}

class _SettingsEngineSectionState extends ConsumerState<SettingsEngineSection> {
  bool _autoStart = true;
  bool _showLog = false;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(sharedPreferencesProvider);
    _autoStart = prefs?.getBool(kAutoStartEnginePrefsKey) ?? true;
  }

  void _toggleAutoStart(bool value) {
    setState(() => _autoStart = value);
    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs != null) {
      unawaited(prefs.setBool(kAutoStartEnginePrefsKey, value));
    }
    if (value) {
      unawaited(
        ref.read(engineSupervisorControllerProvider.notifier).startEngine(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final state = ref.watch(engineSupervisorControllerProvider);
    final notifier = ref.read(engineSupervisorControllerProvider.notifier);

    final (statusLabel, statusColor, statusIcon) = switch (state) {
      EngineSupervisorStopped() => (
        'Stopped — engine not supervised',
        colors.textMuted,
        LucideIcons.circleOff,
      ),
      EngineSupervisorStarting() => (
        'Starting — waiting for /api/health…',
        colors.accentAmber,
        LucideIcons.loaderCircle,
      ),
      EngineSupervisorRunning(adoptedExisting: true) => (
        'Running — adopted existing engine on :3333',
        colors.statusSuccess,
        LucideIcons.checkCircle2,
      ),
      EngineSupervisorRunning(:final pid) => (
        'Running — supervised engine (pid ${pid ?? '?'})',
        colors.statusSuccess,
        LucideIcons.checkCircle2,
      ),
      EngineSupervisorFailed(:final message) => (
        'Failed — $message',
        colors.statusError,
        LucideIcons.alertTriangle,
      ),
    };

    final logPath = notifier.logFilePath;
    final logLines = _showLog ? notifier.recentLogLines() : const <String>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Engine supervision', style: typo.sectionLabel),
        SizedBox(height: metrics.sp8),
        Container(
          padding: EdgeInsets.all(metrics.sp12),
          decoration: BoxDecoration(
            color: colors.bgSurface,
            borderRadius: BorderRadius.circular(metrics.radiusSmall),
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(statusIcon, size: metrics.iconSm, color: statusColor),
                  SizedBox(width: metrics.sp8),
                  Expanded(
                    child: Text(
                      statusLabel,
                      style: typo.small.copyWith(color: colors.textPrimary),
                    ),
                  ),
                ],
              ),
              SizedBox(height: metrics.sp12),
              Wrap(
                spacing: metrics.sp8,
                runSpacing: metrics.sp8,
                children: [
                  WafaButton(
                    variant: WafaButtonVariant.primary,
                    compact: true,
                    icon: LucideIcons.play,
                    label: 'Start engine',
                    semanticLabel: 'Start local engine',
                    onPressed:
                        state is EngineSupervisorStarting ||
                            state is EngineSupervisorRunning
                        ? null
                        : () => unawaited(notifier.startEngine()),
                  ),
                  WafaButton(
                    variant: WafaButtonVariant.secondary,
                    compact: true,
                    icon: LucideIcons.square,
                    label: 'Stop engine',
                    semanticLabel: 'Stop supervised engine',
                    onPressed:
                        state is EngineSupervisorRunning &&
                            !state.adoptedExisting
                        ? () => unawaited(notifier.stopEngine())
                        : null,
                  ),
                  WafaButton(
                    variant: WafaButtonVariant.secondary,
                    compact: true,
                    icon: LucideIcons.scrollText,
                    label: _showLog ? 'Hide log' : 'View log',
                    semanticLabel: 'Toggle engine log viewer',
                    onPressed: () => setState(() => _showLog = !_showLog),
                  ),
                ],
              ),
              SizedBox(height: metrics.sp12),
              Row(
                children: [
                  Icon(
                    LucideIcons.rocket,
                    size: metrics.iconSm,
                    color: _autoStart ? colors.accentSky : colors.textMuted,
                  ),
                  SizedBox(width: metrics.sp8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Auto-start engine on launch',
                          style: typo.small.copyWith(color: colors.textPrimary),
                        ),
                        Text(
                          'Probe :3333, spawn the backend if offline, '
                          'and stop it when the app quits',
                          style: typo.micro,
                        ),
                      ],
                    ),
                  ),
                  WafaButton(
                    variant: WafaButtonVariant.secondary,
                    compact: true,
                    active: _autoStart,
                    label: _autoStart ? 'On' : 'Off',
                    semanticLabel: 'Toggle auto-start engine',
                    onPressed: () => _toggleAutoStart(!_autoStart),
                  ),
                ],
              ),
              if (_showLog) ...[
                SizedBox(height: metrics.sp12),
                if (logPath != null) Text(logPath, style: typo.micro),
                SizedBox(height: metrics.sp4),
                Container(
                  constraints: const BoxConstraints(maxHeight: 180),
                  padding: EdgeInsets.all(metrics.sp8),
                  decoration: BoxDecoration(
                    color: colors.bgBase,
                    borderRadius: BorderRadius.circular(metrics.radiusSmall),
                    border: Border.all(color: colors.borderSubtle),
                  ),
                  child: SingleChildScrollView(
                    child: SelectableText(
                      logLines.isEmpty
                          ? '(no engine output yet — start the engine first)'
                          : logLines.join('\n'),
                      style: typo.codeSmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: metrics.sp8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: WafaButton(
                    variant: WafaButtonVariant.secondary,
                    compact: true,
                    icon: LucideIcons.refreshCw,
                    label: 'Refresh log',
                    semanticLabel: 'Refresh engine log',
                    onPressed: () => setState(() {}),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
