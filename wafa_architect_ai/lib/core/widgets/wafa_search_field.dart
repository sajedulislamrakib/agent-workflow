import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/wafa_theme.dart';

/// Compact dark search input with leading search icon and clear button.
class WafaSearchField extends StatefulWidget {
  const WafaSearchField({
    super.key,
    required this.controller,
    this.focusNode,
    this.placeholder = 'Search...',
    this.semanticLabel,
    this.onChanged,
    this.onClear,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String placeholder;
  final String? semanticLabel;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onClear;

  @override
  State<WafaSearchField> createState() => _WafaSearchFieldState();
}

class _WafaSearchFieldState extends State<WafaSearchField> {
  late FocusNode _focusNode = widget.focusNode ?? FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(WafaSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      _focusNode.removeListener(_onFocusChange);
      if (oldWidget.focusNode == null) _focusNode.dispose();
      _focusNode = widget.focusNode ?? FocusNode();
      _focusNode.addListener(_onFocusChange);
      _focused = _focusNode.hasFocus;
    }
    if (oldWidget.controller != widget.controller) {
      // No persistent controller listener is kept (see clear button), so
      // swapping controllers needs no rebind beyond the new build.
      setState(() {});
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    if (widget.focusNode == null) {
      _focusNode.dispose();
    }
    super.dispose();
  }

  void _onFocusChange() {
    if (mounted) setState(() => _focused = _focusNode.hasFocus);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    return Semantics(
      textField: true,
      label: widget.semanticLabel ?? widget.placeholder,
      child: AnimatedContainer(
        duration: metrics.motionOrZero(context, metrics.motionFast),
        height: metrics.controlHeight,
        decoration: BoxDecoration(
          color: colors.bgElevated,
          borderRadius: BorderRadius.circular(metrics.radiusSmall),
          border: Border.all(
            color: _focused ? colors.accentSky : colors.borderSubtle,
            width: _focused ? metrics.accentBarWidth : metrics.borderWidth,
          ),
        ),
        padding: EdgeInsets.symmetric(horizontal: metrics.sp8),
        child: Row(
          children: [
            Icon(
              LucideIcons.search,
              size: metrics.iconSm,
              color: colors.textMuted,
            ),
            SizedBox(width: metrics.sp8),
            Expanded(
              child: TextField(
                controller: widget.controller,
                focusNode: _focusNode,
                onChanged: widget.onChanged,
                style: typo.small.copyWith(color: colors.textPrimary),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                  hintText: widget.placeholder,
                  hintStyle: typo.small.copyWith(color: colors.textMuted),
                ),
              ),
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: widget.controller,
              builder: (context, value, _) {
                if (value.text.isEmpty) return const SizedBox.shrink();
                return Semantics(
                  button: true,
                  label: 'Clear search',
                  child: InkWell(
                    onTap: () {
                      widget.controller.clear();
                      widget.onChanged?.call('');
                      widget.onClear?.call();
                    },
                    borderRadius: BorderRadius.circular(metrics.radiusSmall),
                    child: Padding(
                      padding: EdgeInsets.all(metrics.sp4),
                      child: Icon(
                        LucideIcons.x,
                        size: metrics.sp12,
                        color: colors.textMuted,
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
