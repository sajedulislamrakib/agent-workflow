import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../workspace/application/workspace_controller.dart';
import '../application/layout_controller.dart';
import '../application/theme_controller.dart';
import 'settings_appearance_section.dart';
import 'settings_engine_section.dart';

/// "General & Engine" settings pane: endpoint, appearance, fast mode,
/// editor defaults, engine supervision, and the keyboard reference.
class SettingsGeneralSection extends ConsumerStatefulWidget {
  const SettingsGeneralSection({super.key});

  @override
  ConsumerState<SettingsGeneralSection> createState() =>
      _SettingsGeneralSectionState();
}

class _SettingsGeneralSectionState
    extends ConsumerState<SettingsGeneralSection> {
  late final TextEditingController _endpointController;

  @override
  void initState() {
    super.initState();
    _endpointController = TextEditingController(
      text: ref.read(modelContextProvider).endpoint,
    );
  }

  @override
  void dispose() {
    _endpointController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;
    final modelContext = ref.watch(modelContextProvider);
    final themeMode = ref.watch(themeControllerProvider);
    final wsState = ref.watch(workspaceControllerProvider);

    if (_endpointController.text.isEmpty) {
      _endpointController.text = modelContext.endpoint;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'ENGINE ENDPOINT — LIVE (http://localhost:3333)',
          style: typo.sectionLabel,
        ),
        SizedBox(height: metrics.sp8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: WafaLabeledField(
                label: 'HOST:PORT',
                controller: _endpointController,
                hintText: 'localhost:3333',
              ),
            ),
            SizedBox(width: metrics.sp8),
            WafaButton(
              variant: WafaButtonVariant.primary,
              compact: true,
              icon: LucideIcons.save,
              label: 'Save Endpoint',
              semanticLabel: 'Save engine endpoint',
              onPressed: () {
                final endpoint = _endpointController.text.trim();
                if (endpoint.isEmpty) return;
                ref
                    .read(modelContextProvider.notifier)
                    .update(modelContext.copyWith(endpoint: endpoint));
                ref
                    .read(toastControllerProvider.notifier)
                    .push('Saved endpoint: $endpoint', WafaToastTone.success);
              },
            ),
          ],
        ),
        SizedBox(height: metrics.sp20),
        SettingsAppearanceSection(
          themeMode: themeMode,
          onChanged: (mode) =>
              ref.read(themeControllerProvider.notifier).setMode(mode),
        ),
        SizedBox(height: metrics.sp20),
        _ToggleRow(
          icon: LucideIcons.zap,
          label: 'Fast Mode',
          description: 'Prefer low-latency models for chat replies',
          value: modelContext.fastMode,
          onChanged: (value) => ref
              .read(modelContextProvider.notifier)
              .update(modelContext.copyWith(fastMode: value)),
        ),
        SizedBox(height: metrics.sp8),
        const SettingsEngineSection(),
        SizedBox(height: metrics.sp20),
        Text('Editor defaults', style: typo.sectionLabel),
        SizedBox(height: metrics.sp8),
        Container(
          padding: EdgeInsets.all(metrics.sp12),
          decoration: BoxDecoration(
            color: colors.bgSurface,
            borderRadius: BorderRadius.circular(metrics.radiusSmall),
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(
                    LucideIcons.wrapText,
                    size: metrics.iconSm,
                    color: colors.textMuted,
                  ),
                  SizedBox(width: metrics.sp8),
                  Expanded(
                    child: Text('Wrap lines by default', style: typo.small),
                  ),
                  WafaButton(
                    variant: WafaButtonVariant.secondary,
                    compact: true,
                    active: wsState.wrapLines,
                    label: wsState.wrapLines ? 'On' : 'Off',
                    onPressed: () => ref
                        .read(workspaceControllerProvider.notifier)
                        .toggleWrapLines(),
                  ),
                ],
              ),
              SizedBox(height: metrics.sp12),
              Row(
                children: [
                  Icon(
                    LucideIcons.type,
                    size: metrics.iconSm,
                    color: colors.textMuted,
                  ),
                  SizedBox(width: metrics.sp8),
                  Expanded(child: Text('Code font size', style: typo.small)),
                  WafaButton(
                    variant: WafaButtonVariant.icon,
                    compact: true,
                    icon: LucideIcons.minus,
                    tooltip: 'Decrease font size',
                    semanticLabel: 'Decrease code font size',
                    onPressed: () => ref
                        .read(workspaceControllerProvider.notifier)
                        .changeFontSize(-1),
                  ),
                  SizedBox(
                    width: metrics.sp32,
                    child: Text(
                      '${wsState.codeFontSize.toStringAsFixed(0)}pt',
                      textAlign: TextAlign.center,
                      style: typo.small.copyWith(color: colors.textPrimary),
                    ),
                  ),
                  WafaButton(
                    variant: WafaButtonVariant.icon,
                    compact: true,
                    icon: LucideIcons.plus,
                    tooltip: 'Increase font size',
                    semanticLabel: 'Increase code font size',
                    onPressed: () => ref
                        .read(workspaceControllerProvider.notifier)
                        .changeFontSize(1),
                  ),
                ],
              ),
            ],
          ),
        ),
        SizedBox(height: metrics.sp20),
        Text('Keyboard shortcuts', style: typo.sectionLabel),
        SizedBox(height: metrics.sp8),
        const _KeyboardReference(),
      ],
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.icon,
    required this.label,
    required this.description,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final String description;
  final bool value;
  final ValueChanged<bool> onChanged;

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
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: typo.small.copyWith(color: colors.textPrimary),
                ),
                Text(description, style: typo.micro),
              ],
            ),
          ),
          SizedBox(width: metrics.sp8),
          WafaButton(
            variant: WafaButtonVariant.secondary,
            compact: true,
            active: value,
            label: value ? 'On' : 'Off',
            onPressed: () => onChanged(!value),
          ),
        ],
      ),
    );
  }
}

class _KeyboardReference extends StatelessWidget {
  const _KeyboardReference();

  static const _rows = [
    ('⌘N', 'New session'),
    ('⌘K', 'Command palette'),
    ('⌘,', 'Open Settings'),
    ('⌘B', 'Toggle sidebar'),
    ('⌘\\', 'Toggle explorer'),
    ('⌘F', 'Focus search'),
    ('⌘Enter', 'Approve blueprint'),
    ('⌘⇧L', 'Toggle theme'),
    ('⌘⇧C', 'Copy active file'),
    ('Esc', 'Close / stop generation'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Container(
      padding: EdgeInsets.all(metrics.sp12),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(metrics.radiusSmall),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        children: [
          for (var i = 0; i < _rows.length; i++)
            Padding(
              padding: EdgeInsets.symmetric(vertical: metrics.sp4 / 2),
              child: Row(
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: metrics.sp8,
                      vertical: metrics.sp4 / 2,
                    ),
                    decoration: BoxDecoration(
                      color: colors.bgElevated,
                      borderRadius: BorderRadius.circular(metrics.radiusSmall),
                      border: Border.all(color: colors.borderSubtle),
                    ),
                    child: Text(
                      _rows[i].$1,
                      style: typo.codeSmall.copyWith(color: colors.textPrimary),
                    ),
                  ),
                  SizedBox(width: metrics.sp12),
                  Expanded(child: Text(_rows[i].$2, style: typo.small)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
