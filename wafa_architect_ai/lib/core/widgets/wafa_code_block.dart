import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/wafa_theme.dart';
import '../utils/code_highlighter.dart';
import 'wafa_button.dart';

/// Syntax-highlighted fenced code block with Copy and "Open in Inspector" actions.
class WafaCodeBlock extends StatefulWidget {
  const WafaCodeBlock({
    super.key,
    required this.language,
    required this.code,
    this.filePath,
    this.onOpenInInspector,
    this.onCopied,
  });

  final String language;
  final String code;
  final String? filePath;
  final ValueChanged<String>? onOpenInInspector;
  final ValueChanged<String>? onCopied;

  @override
  State<WafaCodeBlock> createState() => _WafaCodeBlockState();
}

class _WafaCodeBlockState extends State<WafaCodeBlock> {
  bool _copied = false;
  Timer? _resetTimer;

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }

  void _handleCopy() {
    Clipboard.setData(ClipboardData(text: widget.code));
    setState(() => _copied = true);
    widget.onCopied?.call(
      'Copied ${widget.filePath ?? widget.language} snippet',
    );
    _resetTimer?.cancel();
    _resetTimer = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    final langLabel = (widget.language.isEmpty ? 'text' : widget.language)
        .toUpperCase();

    return Container(
      margin: EdgeInsets.symmetric(vertical: metrics.sp8),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: BorderRadius.circular(metrics.radiusMedium),
        border: Border.all(color: colors.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: metrics.sp12,
              vertical: metrics.sp4 + metrics.sp4 / 2,
            ),
            decoration: BoxDecoration(
              color: colors.bgElevated,
              border: Border(
                bottom: BorderSide(
                  color: colors.borderSubtle,
                  width: metrics.borderWidth,
                ),
              ),
            ),
            child: Row(
              children: [
                Text(
                  langLabel,
                  style: typo.sectionLabel.copyWith(color: colors.accentSky),
                ),
                if (widget.filePath != null && widget.filePath!.isNotEmpty) ...[
                  SizedBox(width: metrics.sp8),
                  Expanded(
                    child: Text(
                      widget.filePath!,
                      style: typo.codeSmall.copyWith(
                        color: colors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ] else
                  const Spacer(),
                WafaButton(
                  variant: WafaButtonVariant.ghost,
                  compact: true,
                  icon: _copied ? LucideIcons.check : LucideIcons.copy,
                  label: _copied ? 'Copied' : 'Copy',
                  foregroundOverride: _copied ? colors.statusSuccess : null,
                  onPressed: _handleCopy,
                ),
                if (widget.filePath != null &&
                    widget.filePath!.isNotEmpty &&
                    widget.onOpenInInspector != null) ...[
                  SizedBox(width: metrics.sp4),
                  WafaButton(
                    variant: WafaButtonVariant.ghost,
                    compact: true,
                    icon: LucideIcons.externalLink,
                    label: 'Open in Inspector',
                    foregroundOverride: colors.accentSky,
                    onPressed: () =>
                        widget.onOpenInInspector!(widget.filePath!),
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: metrics.sp12 + metrics.sp4 / 2,
              vertical: metrics.sp12,
            ),
            child: HighlightedCodeLines(
              code: widget.code,
              language: widget.language,
            ),
          ),
        ],
      ),
    );
  }
}
