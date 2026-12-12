import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/wafa_theme.dart';
import '../domain/mail_body_formatter.dart';

/// Friendly, readable rendering of an opened mail body.
///
/// The raw body is cleaned by [readableMailBody] (tags/CSS/entities
/// removed), then laid out with generous line height, tappable links,
/// bullet lines, and a muted quoted-reply section behind a
/// "Show earlier messages" toggle. Falls back to a friendly empty
/// message when nothing readable remains.
class MailBodyView extends StatefulWidget {
  const MailBodyView({super.key, required this.rawBody});

  final String rawBody;

  @override
  State<MailBodyView> createState() => _MailBodyViewState();
}

class _MailBodyViewState extends State<MailBodyView> {
  bool _showQuote = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.wafaColors;
    final metrics = context.wafaMetrics;
    final typo = context.wafaType;

    final clean = readableMailBody(widget.rawBody);
    if (clean.isEmpty) {
      return Text(
        'This message has no readable text.',
        style: typo.small.copyWith(color: colors.textMuted),
      );
    }

    final main = trimQuotedReply(clean);
    final hasQuote = main != clean;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _paragraphs(context, main),
        if (hasQuote) ...[
          SizedBox(height: metrics.sp12),
          TextButton(
            onPressed: () => setState(() => _showQuote = !_showQuote),
            style: TextButton.styleFrom(
              foregroundColor: colors.accentSky,
              padding: EdgeInsets.symmetric(horizontal: metrics.sp4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              _showQuote ? 'Hide earlier messages' : 'Show earlier messages',
              style: typo.uiLabel,
            ),
          ),
          if (_showQuote) ...[
            SizedBox(height: metrics.sp8),
            Container(
              padding: EdgeInsets.only(left: metrics.sp12),
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(color: colors.borderStrong, width: 2),
                ),
              ),
              child: _paragraphs(
                context,
                clean.substring(main.length).trim(),
                muted: true,
              ),
            ),
          ],
        ],
      ],
    );
  }

  Widget _paragraphs(BuildContext context, String text, {bool muted = false}) {
    final metrics = context.wafaMetrics;
    final blocks = text
        .split(RegExp(r'\n{2,}'))
        .map((b) => b.trim())
        .where((b) => b.isNotEmpty)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < blocks.length; i++) ...[
          if (i > 0) SizedBox(height: metrics.sp12),
          _block(context, blocks[i], muted: muted),
        ],
      ],
    );
  }

  Widget _block(BuildContext context, String block, {bool muted = false}) {
    final lines = block.split('\n');
    final bullets = lines.where((l) => l.startsWith('•')).length;
    final isList = lines.length > 1 && bullets * 2 >= lines.length;

    if (isList) {
      final metrics = context.wafaMetrics;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final line in lines)
            if (line.trim().isNotEmpty)
              Padding(
                padding: EdgeInsets.only(bottom: metrics.sp4),
                child: _line(context, line, muted: muted),
              ),
        ],
      );
    }

    // Short, shouty first line reads as a heading.
    final theme = Theme.of(context).extension<WafaTypography>()!;
    final first = lines.first;
    final looksHeading =
        lines.length == 1 &&
        first.length <= 80 &&
        !first.endsWith('.') &&
        !first.endsWith(',') &&
        !first.endsWith(':') &&
        !first.endsWith('?') &&
        !first.endsWith('!');

    return _line(
      context,
      block,
      muted: muted,
      style: looksHeading
          ? theme.heading.copyWith(
              color: context.wafaColors.textPrimary,
              fontSize: theme.heading.fontSize,
            )
          : null,
    );
  }

  Widget _line(
    BuildContext context,
    String text, {
    bool muted = false,
    TextStyle? style,
  }) {
    final colors = context.wafaColors;
    final base =
        style ??
        context.wafaType.body.copyWith(
          color: muted ? colors.textMuted : colors.textSecondary,
          height: 1.55,
        );

    final spans = _spans(context, text, base);
    return RichText(text: TextSpan(children: spans));
  }

  List<InlineSpan> _spans(BuildContext context, String text, TextStyle base) {
    final colors = context.wafaColors;
    final linkStyle = base.copyWith(
      color: colors.accentSky,
      decoration: TextDecoration.underline,
    );

    final urlPattern = RegExp(r'https?://[^\s<>\]\)]+|www\.[^\s<>\]\)]+');
    final spans = <InlineSpan>[];
    var cursor = 0;

    for (final match in urlPattern.allMatches(text)) {
      if (match.start > cursor) {
        spans.add(
          TextSpan(text: text.substring(cursor, match.start), style: base),
        );
      }
      final url = match.group(0)!;
      final target = url.startsWith('www.') ? 'https://$url' : url;
      spans.add(
        TextSpan(
          text: url,
          style: linkStyle,
          recognizer: TapGestureRecognizer()
            ..onTap = () => launchUrl(Uri.parse(target)),
        ),
      );
      cursor = match.end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor), style: base));
    }
    if (spans.isEmpty) spans.add(TextSpan(text: text, style: base));
    return spans;
  }
}
