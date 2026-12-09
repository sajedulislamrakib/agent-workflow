import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/wafa_theme.dart';
import '../../../core/widgets/widgets.dart';

class QuickActionPrompt {
  const QuickActionPrompt({required this.label, required this.prompt});

  final String label;
  final String prompt;
}

const List<QuickActionPrompt> kQuickActionPrompts = [
  QuickActionPrompt(
    label: 'List Workspaces',
    prompt:
        'List all active workspaces under ~/workspaces and summarize their stack health.',
  ),
  QuickActionPrompt(
    label: 'Scaffold Flutter App',
    prompt:
        'Propose a 4-phase Blueprint for a new macOS Flutter Material 3 feature module with Riverpod.',
  ),
  QuickActionPrompt(
    label: 'Search Latest Docs',
    prompt:
        'Search pub.dev for the latest multi_split_view and macos_window_utils desktop patterns.',
  ),
  QuickActionPrompt(
    label: 'Review My Code',
    prompt:
        'Review lib/core/theme/wafa_theme.dart and lib/features/shell/presentation/wafa_shell_screen.dart for WCAG AA contrast and null-safety edge cases.',
  ),
];

/// Floating bottom smart composer supporting 1–8 auto-expanding lines,
/// Enter-to-send / Shift+Enter-for-newline, context attachment, and Stop button.
class SmartComposer extends StatefulWidget {
  const SmartComposer({
    super.key,
    required this.isStreaming,
    required this.engineConnected,
    required this.endpoint,
    required this.activeWorkspaceName,
    required this.attachableFilePaths,
    required this.onSendPrompt,
    required this.onStopGeneration,
    required this.onRetryEngine,
  });

  final bool isStreaming;
  final bool engineConnected;
  final String endpoint;
  final String? activeWorkspaceName;
  final List<String> attachableFilePaths;
  final void Function(String prompt, List<String> attachedContext) onSendPrompt;
  final VoidCallback onStopGeneration;
  final VoidCallback onRetryEngine;

  @override
  State<SmartComposer> createState() => _SmartComposerState();
}

class _SmartComposerState extends State<SmartComposer> {
  final TextEditingController _inputController = TextEditingController();
  late final FocusNode _inputFocusNode;
  final OverlayPortalController _attachPortal = OverlayPortalController();
  final LayerLink _attachLink = LayerLink();
  final List<String> _attachedContext = [];
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _inputFocusNode = FocusNode(onKeyEvent: _handleComposerKey);
    _inputFocusNode.addListener(() {
      if (mounted) setState(() => _focused = _inputFocusNode.hasFocus);
    });
    _inputController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _inputController.dispose();
    _inputFocusNode.dispose();
    super.dispose();
  }

  KeyEventResult _handleComposerKey(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent &&
        (event.logicalKey == LogicalKeyboardKey.enter ||
            event.logicalKey == LogicalKeyboardKey.numpadEnter)) {
      final isShift = HardwareKeyboard.instance.isShiftPressed;
      if (!isShift) {
        _send();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  void _send() {
    final cleaned = _inputController.text.trim();
    if (cleaned.isEmpty || widget.isStreaming || !widget.engineConnected) {
      return;
    }
    widget.onSendPrompt(cleaned, List<String>.unmodifiable(_attachedContext));
    _inputController.clear();
    setState(_attachedContext.clear);
  }

  void _toggleAttachment(String item) {
    setState(() {
      if (_attachedContext.contains(item)) {
        _attachedContext.remove(item);
      } else {
        _attachedContext.add(item);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    final canSend = _inputController.text.trim().isNotEmpty &&
        widget.engineConnected &&
        !widget.isStreaming;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.engineConnected) ...[
          Container(
            margin: EdgeInsets.only(bottom: metrics.sp8),
            padding: EdgeInsets.symmetric(
              horizontal: metrics.sp12 + metrics.sp4 / 2,
              vertical: metrics.sp8,
            ),
            decoration: BoxDecoration(
              color: colors.tintFill(colors.statusError),
              borderRadius: BorderRadius.circular(metrics.radiusMedium),
              border: Border.all(color: colors.tintBorder(colors.statusError)),
            ),
            child: Row(
              children: [
                Icon(
                  LucideIcons.wifiOff,
                  size: metrics.iconMd,
                  color: colors.statusError,
                ),
                SizedBox(width: metrics.sp8),
                Expanded(
                  child: Text(
                    'Local LangGraph engine at ${widget.endpoint} is unreachable. Reconnect to send workspace commands.',
                    style: typo.small.copyWith(color: colors.statusError),
                  ),
                ),
                SizedBox(width: metrics.sp12),
                WafaButton(
                  variant: WafaButtonVariant.secondary,
                  compact: true,
                  label: 'Retry',
                  onPressed: widget.onRetryEngine,
                ),
              ],
            ),
          ),
        ],
        Wrap(
          spacing: metrics.sp4 + metrics.sp4 / 2,
          runSpacing: metrics.sp4 + metrics.sp4 / 2,
          children: [
            for (final qa in kQuickActionPrompts)
              WafaChip(
                label: qa.label,
                onTap: () {
                  _inputController.text = qa.prompt;
                  _inputController.selection = TextSelection.collapsed(
                    offset: _inputController.text.length,
                  );
                  _inputFocusNode.requestFocus();
                },
              ),
          ],
        ),
        SizedBox(height: metrics.sp8),
        AnimatedContainer(
          duration: metrics.motionOrZero(context, metrics.motionFast),
          decoration: BoxDecoration(
            color: colors.bgElevated,
            borderRadius: BorderRadius.circular(metrics.radiusLarge),
            border: Border.all(
              color: _focused ? colors.borderStrong : colors.borderSubtle,
              width: metrics.borderWidth,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_attachedContext.isNotEmpty)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: metrics.sp12 + metrics.sp4 / 2,
                    vertical: metrics.sp8,
                  ),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: colors.borderSubtle),
                    ),
                  ),
                  child: Wrap(
                    spacing: metrics.sp4 + metrics.sp4 / 2,
                    runSpacing: metrics.sp4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('Context:', style: typo.micro),
                      for (final item in _attachedContext)
                        WafaChip(
                          label: item,
                          tone: WafaChipTone.sky,
                          onRemove: () => _toggleAttachment(item),
                        ),
                    ],
                  ),
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  metrics.sp12 + metrics.sp4 / 2,
                  metrics.sp12,
                  metrics.sp12 + metrics.sp4 / 2,
                  metrics.sp8,
                ),
                child: TextField(
                  key: const Key('smart-composer-field'),
                  controller: _inputController,
                  focusNode: _inputFocusNode,
                  enabled: widget.engineConnected,
                  minLines: 1,
                  maxLines: 8,
                  keyboardType: TextInputType.multiline,
                  style: typo.body,
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                    hintText: widget.engineConnected
                        ? 'Ask Wafa to design, inspect, or edit your workspace...'
                        : 'Reconnect to ${widget.endpoint} to resume...',
                    hintStyle: typo.body.copyWith(color: colors.textMuted),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  metrics.sp8 + metrics.sp4 / 2,
                  metrics.sp4,
                  metrics.sp8 + metrics.sp4 / 2,
                  metrics.sp8 + metrics.sp4 / 2,
                ),
                child: Row(
                  children: [
                    CompositedTransformTarget(
                      link: _attachLink,
                      child: OverlayPortal(
                        controller: _attachPortal,
                        overlayChildBuilder: (_) => Stack(
                          children: [
                            Positioned.fill(
                              child: GestureDetector(
                                behavior: HitTestBehavior.translucent,
                                onTap: _attachPortal.hide,
                              ),
                            ),
                            CompositedTransformFollower(
                              link: _attachLink,
                              targetAnchor: Alignment.topLeft,
                              followerAnchor: Alignment.bottomLeft,
                              offset: Offset(0, -metrics.sp8),
                              child: _AttachContextMenu(
                                activeWorkspaceName: widget.activeWorkspaceName,
                                filePaths: widget.attachableFilePaths,
                                attached: _attachedContext,
                                onToggle: _toggleAttachment,
                              ),
                            ),
                          ],
                        ),
                        child: WafaButton(
                          variant: WafaButtonVariant.ghost,
                          compact: true,
                          icon: LucideIcons.paperclip,
                          label: 'Attach Context',
                          tooltip: 'Attach workspace or file context',
                          onPressed: _attachPortal.toggle,
                        ),
                      ),
                    ),
                    SizedBox(width: metrics.sp8),
                    Expanded(
                      child: Text(
                        'Enter to send • Shift+Enter for newline',
                        textAlign: TextAlign.right,
                        style: typo.micro,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(width: metrics.sp12),
                    if (widget.isStreaming)
                      WafaButton(
                        variant: WafaButtonVariant.secondary,
                        compact: true,
                        icon: LucideIcons.square,
                        label: 'Stop',
                        tooltip: 'Stop generation',
                        shortcut: 'Esc',
                        foregroundOverride: colors.statusError,
                        borderColorOverride:
                            colors.tintBorder(colors.statusError),
                        onPressed: widget.onStopGeneration,
                      )
                    else
                      WafaButton(
                        variant: WafaButtonVariant.primary,
                        compact: true,
                        icon: LucideIcons.arrowUp,
                        label: 'Send',
                        tooltip: 'Send message',
                        shortcut: 'Enter',
                        onPressed: canSend ? _send : null,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AttachContextMenu extends StatelessWidget {
  const _AttachContextMenu({
    required this.activeWorkspaceName,
    required this.filePaths,
    required this.attached,
    required this.onToggle,
  });

  final String? activeWorkspaceName;
  final List<String> filePaths;
  final List<String> attached;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Material(
      color: Colors.transparent,
      child: Container(
        width: metrics.sp32 * 8 + metrics.sp24,
        constraints: BoxConstraints(maxHeight: metrics.sp32 * 8),
        padding: EdgeInsets.all(metrics.sp8 + metrics.sp4 / 2),
        decoration: BoxDecoration(
          color: colors.bgElevated,
          borderRadius: BorderRadius.circular(metrics.radiusMedium),
          border: Border.all(color: colors.borderStrong),
          boxShadow: metrics.overlayShadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: metrics.sp4),
              child: Text('WORKSPACE & FILES', style: typo.sectionLabel),
            ),
            SizedBox(height: metrics.sp4 + metrics.sp4 / 2),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  if (activeWorkspaceName != null)
                    _AttachItemRow(
                      label: '$activeWorkspaceName/',
                      trailing: 'Workspace',
                      selected: attached.contains(activeWorkspaceName),
                      onTap: () => onToggle(activeWorkspaceName!),
                    ),
                  for (final path in filePaths)
                    _AttachItemRow(
                      label: path,
                      selected: attached.contains(path),
                      isCode: true,
                      onTap: () => onToggle(path),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AttachItemRow extends StatelessWidget {
  const _AttachItemRow({
    required this.label,
    this.trailing,
    required this.selected,
    this.isCode = false,
    required this.onTap,
  });

  final String label;
  final String? trailing;
  final bool selected;
  final bool isCode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(metrics.radiusSmall),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: metrics.sp8,
          vertical: metrics.sp4 + metrics.sp4 / 2,
        ),
        decoration: BoxDecoration(
          color: selected ? colors.bgSelected : Colors.transparent,
          borderRadius: BorderRadius.circular(metrics.radiusSmall),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: (isCode ? typo.codeSmall : typo.small).copyWith(
                  color: selected ? colors.accentSky : colors.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (trailing != null)
              Text(trailing!, style: typo.micro),
          ],
        ),
      ),
    );
  }
}
