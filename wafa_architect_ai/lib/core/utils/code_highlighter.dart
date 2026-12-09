import 'package:flutter/material.dart';
import 'package:re_highlight/languages/all.dart';
import 'package:re_highlight/re_highlight.dart';

import '../theme/wafa_theme.dart';

/// Shared syntax highlighter backed by [re_highlight] using Wafa theme tokens.
final Highlight wafaHighlightEngine = Highlight()
  ..registerLanguages(builtinAllLanguages);

Map<String, TextStyle> buildWafaHighlightTheme(WafaColors colors) {
  return {
    'root': TextStyle(color: colors.textPrimary),
    'comment': TextStyle(
      color: colors.textMuted,
      fontStyle: FontStyle.italic,
    ),
    'quote': TextStyle(
      color: colors.textMuted,
      fontStyle: FontStyle.italic,
    ),
    'keyword': TextStyle(color: colors.accentSky),
    'selector-tag': TextStyle(color: colors.accentSky),
    'doctag': TextStyle(color: colors.accentSky),
    'formula': TextStyle(color: colors.accentSky),
    'symbol': TextStyle(color: colors.accentSky),
    'bullet': TextStyle(color: colors.accentSky),
    'link': TextStyle(color: colors.accentSky),
    'meta': TextStyle(color: colors.accentAmber),
    'title': TextStyle(color: colors.accentSky),
    'title.class_': TextStyle(color: colors.accentAmber),
    'class-title': TextStyle(color: colors.accentAmber),
    'type': TextStyle(color: colors.accentAmber),
    'built_in': TextStyle(color: colors.accentAmber),
    'attr': TextStyle(color: colors.textSecondary),
    'variable': TextStyle(color: colors.textPrimary),
    'template-variable': TextStyle(color: colors.accentAmber),
    'string': TextStyle(color: colors.statusSuccess),
    'regexp': TextStyle(color: colors.statusSuccess),
    'addition': TextStyle(color: colors.statusSuccess),
    'attribute': TextStyle(color: colors.statusSuccess),
    'meta-string': TextStyle(color: colors.statusSuccess),
    'number': TextStyle(color: colors.statusError),
    'literal': TextStyle(color: colors.accentSky),
    'deletion': TextStyle(color: colors.statusError),
    'section': TextStyle(color: colors.accentSky),
    'name': TextStyle(color: colors.accentSky),
    'emphasis': const TextStyle(fontStyle: FontStyle.italic),
    'strong': const TextStyle(fontWeight: FontWeight.w600),
  };
}

/// Renders syntax-highlighted source code with optional line numbers and line wrap.
class HighlightedCodeLines extends StatelessWidget {
  const HighlightedCodeLines({
    super.key,
    required this.code,
    required this.language,
    this.showLineNumbers = false,
    this.wrapLines = false,
    this.fontSize,
  });

  final String code;
  final String language;
  final bool showLineNumbers;
  final bool wrapLines;
  final double? fontSize;

  String _normalizeLang(String raw) {
    final cleaned = raw.trim().toLowerCase();
    return switch (cleaned) {
      'ts' || 'tsx' => 'typescript',
      'js' || 'jsx' => 'javascript',
      'yml' => 'yaml',
      'md' => 'markdown',
      'sh' || 'zsh' => 'bash',
      '' => 'plaintext',
      _ => cleaned,
    };
  }

  TextSpan _highlightLine(
    String line,
    String lang,
    TextStyle baseStyle,
    Map<String, TextStyle> themeMap,
  ) {
    if (line.isEmpty) {
      return TextSpan(text: ' ', style: baseStyle);
    }
    try {
      final result = wafaHighlightEngine.highlight(
        code: line,
        language: lang,
        ignoreIllegals: true,
      );
      final renderer = TextSpanRenderer(baseStyle, themeMap);
      result.render(renderer);
      return renderer.span ?? TextSpan(text: line, style: baseStyle);
    } catch (_) {
      return TextSpan(text: line, style: baseStyle);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    final baseStyle = typo.code.copyWith(
      fontSize: fontSize ?? typo.code.fontSize,
      color: colors.textPrimary,
    );
    final lineNumStyle = typo.codeSmall.copyWith(
      fontSize: (fontSize ?? typo.code.fontSize!) - 1,
      color: colors.textMuted,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final themeMap = buildWafaHighlightTheme(colors);
    final lang = _normalizeLang(language);
    final lines = code.split('\n');

    final lineWidgets = <Widget>[
      for (var i = 0; i < lines.length; i++)
        _CodeLineRow(
          lineNumber: i + 1,
          showLineNumber: showLineNumbers,
          wrapLines: wrapLines,
          lineNumStyle: lineNumStyle,
          span: _highlightLine(lines[i], lang, baseStyle, themeMap),
          gutterWidth: metrics.sp32 + metrics.sp12,
          gutterGap: metrics.sp16,
          hoverColor: colors.bgHover.withValues(alpha: 0.4),
        ),
    ];

    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: lineWidgets,
    );

    if (wrapLines) {
      return SelectionArea(child: column);
    }

    return SelectionArea(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: column,
      ),
    );
  }
}

class _CodeLineRow extends StatefulWidget {
  const _CodeLineRow({
    required this.lineNumber,
    required this.showLineNumber,
    required this.wrapLines,
    required this.lineNumStyle,
    required this.span,
    required this.gutterWidth,
    required this.gutterGap,
    required this.hoverColor,
  });

  final int lineNumber;
  final bool showLineNumber;
  final bool wrapLines;
  final TextStyle lineNumStyle;
  final TextSpan span;
  final double gutterWidth;
  final double gutterGap;
  final Color hoverColor;

  @override
  State<_CodeLineRow> createState() => _CodeLineRowState();
}

class _CodeLineRowState extends State<_CodeLineRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final textWidget = Text.rich(
      widget.span,
      softWrap: widget.wrapLines,
    );

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Container(
        color: _hovered ? widget.hoverColor : Colors.transparent,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.showLineNumber)
              SizedBox(
                width: widget.gutterWidth,
                child: Padding(
                  padding: EdgeInsets.only(right: widget.gutterGap),
                  child: Text(
                    '${widget.lineNumber}',
                    textAlign: TextAlign.right,
                    style: widget.lineNumStyle,
                  ),
                ),
              ),
            if (widget.wrapLines)
              Flexible(child: textWidget)
            else
              textWidget,
          ],
        ),
      ),
    );
  }
}
