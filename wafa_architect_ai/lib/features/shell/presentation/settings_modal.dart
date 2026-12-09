import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/shell_models.dart';
import 'settings_appearance_section.dart';

/// Settings & Keyboard Reference modal.
class SettingsModal extends StatefulWidget {
  const SettingsModal({
    super.key,
    required this.open,
    required this.modelContext,
    required this.onClose,
    required this.onSave,
    this.themeMode = ThemeMode.dark,
    this.onChangeThemeMode,
  });

  final bool open;
  final ModelContextConfig modelContext;
  final VoidCallback onClose;
  final ValueChanged<ModelContextConfig> onSave;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode>? onChangeThemeMode;

  @override
  State<SettingsModal> createState() => _SettingsModalState();
}

class _SettingsModalState extends State<SettingsModal> {
  late final TextEditingController _endpointController =
      TextEditingController(text: widget.modelContext.endpoint);

  @override
  void didUpdateWidget(covariant SettingsModal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.open && widget.open) {
      _endpointController.text = widget.modelContext.endpoint;
    }
  }

  @override
  void dispose() {
    _endpointController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.open) return const SizedBox.shrink();

    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    const shortcuts = [
      ('Cmd+N', 'New session'),
      ('Cmd+K', 'Open Command Palette'),
      ('Cmd+B', 'Toggle left sidebar'),
      ('Cmd+\\', 'Toggle right explorer'),
      ('Cmd+F', 'Focus session search'),
      ('Cmd+Enter', 'Approve active Blueprint'),
      ('Esc', 'Stop stream / close modal'),
      ('Cmd+Shift+C', 'Copy active file contents'),
      ('Cmd+Shift+L', 'Toggle light / dark theme'),
    ];

    return Positioned.fill(
      child: GestureDetector(
        onTap: widget.onClose,
        child: ColoredBox(
          color: colors.bgBase.withValues(alpha: 0.72),
          child: Center(
            child: GestureDetector(
              onTap: () {},
              child: Container(
                width: metrics.sp32 * 16,
                decoration: BoxDecoration(
                  color: colors.bgElevated,
                  borderRadius: BorderRadius.circular(metrics.radiusLarge),
                  border: Border.all(color: colors.borderStrong),
                  boxShadow: metrics.overlayShadow,
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SettingsHeader(onClose: widget.onClose),
                    Padding(
                      padding: EdgeInsets.all(metrics.sp16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (widget.onChangeThemeMode != null) ...[
                            SettingsAppearanceSection(
                              themeMode: widget.themeMode,
                              onChanged: widget.onChangeThemeMode!,
                            ),
                            SizedBox(height: metrics.sp20),
                          ],
                          Text(
                            'LOCAL NODE.JS + LANGGRAPH SSE ENDPOINT',
                            style: typo.sectionLabel,
                          ),
                          SizedBox(height: metrics.sp8),
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  height: metrics.controlHeight,
                                  padding: EdgeInsets.symmetric(
                                    horizontal: metrics.sp12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colors.bgSurface,
                                    borderRadius: BorderRadius.circular(
                                      metrics.radiusSmall,
                                    ),
                                    border: Border.all(
                                      color: colors.borderStrong,
                                    ),
                                  ),
                                  alignment: Alignment.centerLeft,
                                  child: TextField(
                                    controller: _endpointController,
                                    style: typo.codeSmall.copyWith(
                                      color: colors.textPrimary,
                                    ),
                                    decoration: const InputDecoration(
                                      isDense: true,
                                      border: InputBorder.none,
                                      contentPadding: EdgeInsets.zero,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: metrics.sp8),
                              WafaButton(
                                variant: WafaButtonVariant.primary,
                                compact: true,
                                label: 'Save',
                                onPressed: () {
                                  final cleaned =
                                      _endpointController.text.trim();
                                  widget.onSave(
                                    widget.modelContext.copyWith(
                                      endpoint: cleaned.isEmpty
                                          ? 'localhost:3333'
                                          : cleaned,
                                    ),
                                  );
                                  widget.onClose();
                                },
                              ),
                            ],
                          ),
                          SizedBox(height: metrics.sp20),
                          Text(
                            'KEYBOARD-FIRST SHORTCUTS',
                            style: typo.sectionLabel,
                          ),
                          SizedBox(height: metrics.sp8),
                          GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            crossAxisSpacing: metrics.sp8,
                            mainAxisSpacing: metrics.sp8,
                            childAspectRatio: 6.2,
                            children: [
                              for (final (key, desc) in shortcuts)
                                _ShortcutTile(shortcut: key, description: desc),
                            ],
                          ),
                          SizedBox(height: metrics.sp16),
                          Container(
                            padding: EdgeInsets.only(top: metrics.sp12),
                            decoration: BoxDecoration(
                              border: Border(
                                top: BorderSide(color: colors.borderSubtle),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Wafa Architect AI · Wafa Tech Lab',
                                    style: typo.micro,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                SizedBox(width: metrics.sp8),
                                Text(
                                  'macOS Desktop Build v1.4.2',
                                  style: typo.micro.copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsHeader extends StatelessWidget {
  const _SettingsHeader({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: metrics.sp16,
        vertical: metrics.sp12,
      ),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.borderSubtle)),
      ),
      child: Row(
        children: [
          Text(
            'Settings & Keyboard Reference',
            style: typo.body.copyWith(fontWeight: FontWeight.w600),
          ),
          const Spacer(),
          WafaButton(
            variant: WafaButtonVariant.icon,
            compact: true,
            icon: LucideIcons.x,
            semanticLabel: 'Close settings',
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}

class _ShortcutTile extends StatelessWidget {
  const _ShortcutTile({
    required this.shortcut,
    required this.description,
  });

  final String shortcut;
  final String description;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: metrics.sp8 + metrics.sp4 / 2,
      ),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(metrics.radiusSmall),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              description,
              style: typo.small,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(width: metrics.sp8),
          Text(
            shortcut,
            style: typo.codeSmall.copyWith(
              fontSize: typo.micro.fontSize,
              color: colors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
