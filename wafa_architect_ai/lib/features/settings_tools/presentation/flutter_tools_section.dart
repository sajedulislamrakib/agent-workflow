import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../application/flutter_tools_controller.dart';

/// Flutter DevTools & Release settings pane: DTD bridge, hot reload/restart,
/// audits, golden QA, native permissions, and release preparation.
class FlutterToolsSection extends ConsumerStatefulWidget {
  const FlutterToolsSection({super.key});

  @override
  ConsumerState<FlutterToolsSection> createState() => _FlutterToolsSectionState();
}

class _FlutterToolsSectionState extends ConsumerState<FlutterToolsSection> {
  final TextEditingController _dtdUri = TextEditingController();
  final TextEditingController _appName = TextEditingController();
  String _auditMode = 'size';
  String _bumpType = 'patch';
  bool _updateGoldens = false;
  final Set<String> _permissions = {'camera', 'location'};

  static const _auditModes = ['size', 'deeplink', 'memory-lint'];
  static const _permissionOptions = [
    'camera',
    'microphone',
    'location',
    'bluetooth',
    'notifications',
    'storage',
  ];
  static const _bumpTypes = ['patch', 'minor', 'major'];

  @override
  void dispose() {
    _dtdUri.dispose();
    _appName.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final state = ref.watch(flutterToolsControllerProvider);
    final notifier = ref.read(flutterToolsControllerProvider.notifier);
    final status = state.status;
    final busy = state.isBusy;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Flutter tools',
                style: typo.sectionLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (state.isLoading && !state.hasLoaded)
              Text('Checking…', style: typo.micro)
            else if (state.isOffline)
              Text('offline defaults', style: typo.micro),
            SizedBox(width: metrics.sp4),
            WafaButton(
              variant: WafaButtonVariant.icon,
              compact: true,
              icon: LucideIcons.refreshCw,
              tooltip: 'Refresh Flutter status',
              semanticLabel: 'Refresh Flutter status',
              onPressed: busy ? null : notifier.load,
            ),
          ],
        ),
        SizedBox(height: metrics.sp8),
        Container(
          padding: EdgeInsets.all(metrics.sp12),
          decoration: BoxDecoration(
            color: colors.bgSurface,
            borderRadius: BorderRadius.circular(metrics.radiusSmall),
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _StatusRow(
                label: 'Dart MCP',
                value: status.dartMcpAvailable ? 'available' : 'unavailable',
                ok: status.dartMcpAvailable,
              ),
              _StatusRow(
                label: 'FVM',
                value: status.fvmDetected ? 'detected' : 'not detected',
                ok: status.fvmDetected,
              ),
              _StatusRow(
                label: 'SDK path',
                value: status.sdkPath.isEmpty ? '—' : status.sdkPath,
                mono: true,
              ),
              _StatusRow(
                label: 'Active DTD',
                value: status.hasActiveDtd ? status.activeDtdUri : 'not connected',
                mono: true,
                ok: status.hasActiveDtd,
              ),
              if (status.availableMcpTools.isNotEmpty) ...[
                SizedBox(height: metrics.sp8),
                Wrap(
                  spacing: metrics.sp4 + metrics.sp4 / 2,
                  runSpacing: metrics.sp4,
                  children: [
                    for (final tool in status.availableMcpTools)
                      WafaChip(label: tool, tone: WafaChipTone.sky),
                  ],
                ),
              ],
            ],
          ),
        ),
        SizedBox(height: metrics.sp12),
        WafaLabeledField(
          label: 'DevTools URI',
          controller: _dtdUri,
          hintText: 'ws://127.0.0.1:8181/...',
          enabled: !busy,
        ),
        SizedBox(height: metrics.sp8),
        Wrap(
          spacing: metrics.sp8,
          runSpacing: metrics.sp8,
          children: [
            WafaButton(
              variant: WafaButtonVariant.primary,
              compact: true,
              icon: LucideIcons.plug,
              label: 'Connect DTD',
              onPressed: busy ? null : () => notifier.connectDtd(_dtdUri.text),
            ),
            WafaButton(
              variant: WafaButtonVariant.secondary,
              compact: true,
              icon: LucideIcons.refreshCw,
              label: 'Hot Reload',
              onPressed: busy ? null : () => notifier.hotReload(),
            ),
            WafaButton(
              variant: WafaButtonVariant.secondary,
              compact: true,
              icon: LucideIcons.rotateCcw,
              label: 'Hot Restart',
              onPressed: busy ? null : () => notifier.hotReload(fullRestart: true),
            ),
          ],
        ),
        SizedBox(height: metrics.sp20),
        Text('App audit', style: typo.sectionLabel),
        SizedBox(height: metrics.sp8),
        Wrap(
          spacing: metrics.sp4 + metrics.sp4 / 2,
          runSpacing: metrics.sp4,
          children: [
            for (final mode in _auditModes)
              WafaChip(
                label: mode,
                tone: _auditMode == mode ? WafaChipTone.sky : WafaChipTone.neutral,
                onTap: busy ? null : () => setState(() => _auditMode = mode),
              ),
          ],
        ),
        SizedBox(height: metrics.sp8),
        Align(
          alignment: Alignment.centerLeft,
          child: WafaButton(
            variant: WafaButtonVariant.secondary,
            compact: true,
            icon: LucideIcons.searchCheck,
            label: 'Run Audit',
            onPressed: busy ? null : () => notifier.audit(_auditMode),
          ),
        ),
        SizedBox(height: metrics.sp20),
        Text('Native permissions', style: typo.sectionLabel),
        SizedBox(height: metrics.sp8),
        Wrap(
          spacing: metrics.sp4 + metrics.sp4 / 2,
          runSpacing: metrics.sp4,
          children: [
            for (final permission in _permissionOptions)
              WafaChip(
                label: permission,
                tone: _permissions.contains(permission)
                    ? WafaChipTone.sky
                    : WafaChipTone.neutral,
                onTap: busy
                    ? null
                    : () => setState(() {
                          if (!_permissions.remove(permission)) {
                            _permissions.add(permission);
                          }
                        }),
              ),
          ],
        ),
        SizedBox(height: metrics.sp8),
        Align(
          alignment: Alignment.centerLeft,
          child: WafaButton(
            variant: WafaButtonVariant.secondary,
            compact: true,
            icon: LucideIcons.shieldCheck,
            label: 'Configure Permissions',
            onPressed: busy
                ? null
                : () => notifier.configurePermissions(_permissions.toList()),
          ),
        ),
        SizedBox(height: metrics.sp20),
        Row(
          children: [
            Expanded(child: Text('Golden tests', style: typo.sectionLabel)),
            Text('Update goldens', style: typo.small),
            SizedBox(width: metrics.sp8),
            WafaButton(
              variant: WafaButtonVariant.secondary,
              compact: true,
              active: _updateGoldens,
              label: _updateGoldens ? 'On' : 'Off',
              onPressed: busy
                  ? null
                  : () => setState(() => _updateGoldens = !_updateGoldens),
            ),
            SizedBox(width: metrics.sp8),
            WafaButton(
              variant: WafaButtonVariant.primary,
              compact: true,
              icon: LucideIcons.image,
              label: 'Run Golden QA',
              onPressed: busy
                  ? null
                  : () => notifier.runGoldenQa(updateGoldens: _updateGoldens),
            ),
          ],
        ),
        SizedBox(height: metrics.sp20),
        Text('Release preparation', style: typo.sectionLabel),
        SizedBox(height: metrics.sp8),
        Wrap(
          spacing: metrics.sp4 + metrics.sp4 / 2,
          runSpacing: metrics.sp4,
          children: [
            for (final bump in _bumpTypes)
              WafaChip(
                label: bump,
                tone: _bumpType == bump ? WafaChipTone.sky : WafaChipTone.neutral,
                onTap: busy ? null : () => setState(() => _bumpType = bump),
              ),
          ],
        ),
        SizedBox(height: metrics.sp8),
        WafaLabeledField(
          label: 'APP NAME (OPTIONAL)',
          controller: _appName,
          hintText: 'Wafa Architect',
          enabled: !busy,
        ),
        SizedBox(height: metrics.sp8),
        Align(
          alignment: Alignment.centerLeft,
          child: WafaButton(
            variant: WafaButtonVariant.primary,
            compact: true,
            icon: LucideIcons.rocket,
            label: busy ? 'Working…' : 'Prepare Release',
            onPressed: busy
                ? null
                : () => notifier.prepareRelease(
                      bumpType: _bumpType,
                      appName: _appName.text.trim().isEmpty
                          ? null
                          : _appName.text.trim(),
                    ),
          ),
        ),
        if (state.lastMessage != null) ...[
          SizedBox(height: metrics.sp12),
          Text(state.lastMessage!, style: typo.small),
        ],
      ],
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.label,
    required this.value,
    this.mono = false,
    this.ok,
  });

  final String label;
  final String value;
  final bool mono;
  final bool? ok;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: metrics.sp4 / 2),
      child: Row(
        children: [
          SizedBox(
            width: metrics.sp32 * 3,
            child: Text(label, style: typo.micro),
          ),
          if (ok != null) ...[
            Icon(
              ok! ? LucideIcons.checkCircle2 : LucideIcons.alertCircle,
              size: metrics.iconSm,
              color: ok! ? colors.statusSuccess : colors.textMuted,
            ),
            SizedBox(width: metrics.sp4),
          ],
          Expanded(
            child: Text(
              value,
              style: (mono ? typo.codeSmall : typo.small)
                  .copyWith(color: colors.textPrimary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
