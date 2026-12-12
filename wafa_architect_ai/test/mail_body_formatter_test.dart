import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafa_architect_ai/core/theme/wafa_theme.dart';
import 'package:wafa_architect_ai/features/productivity/domain/mail_body_formatter.dart';
import 'package:wafa_architect_ai/features/productivity/presentation/mail_body_view.dart';

/// Finds a [RichText] whose plain text contains [needle] (body spans are
/// RichText, not Text widgets).
Finder richTextContaining(String needle) => find.byWidgetPredicate((widget) {
  if (widget is RichText) {
    return widget.text.toPlainText().contains(needle);
  }
  return false;
});

void main() {
  group('readableMailBody', () {
    test('strips the CSS dump that broke the mail view', () {
      const raw =
          'Make a product label easier to understand.\n'
          'u + .generic { background-color:#fff; } '
          'u+.generic img.email-header-wordmark-light{display:none!important;max-height:0!important} '
          '.bellwether-footer { padding:0 !important; } '
          '@media screen and (min-width: 601px) { .bellwether-heading { padding-left:40px !important; } }';

      final clean = readableMailBody(
        '<style>$raw</style><p>Make a product label easier to understand.</p>',
      );

      expect(clean, 'Make a product label easier to understand.');
      expect(clean, isNot(contains('{')));
      expect(clean, isNot(contains('!important')));
    });

    test('strips bare CSS prefix (tags already removed server-side)', () {
      // Real shape captured from the engine: tags gone, CSS remains as
      // text, then &nbsp;&zwnj; padding, then prose.
      const raw =
          'u + .generic { background-color:#fff; } '
          'u+.generic img.email-header-wordmark-light{display:none!important;max-height:0!important} '
          '.bellwether-footer .email-footer-copy { padding:0 !important; font-size:10px !important; } '
          '@media screen and (min-width: 601px) { .bellwether-heading { padding-left:40px !important; } } '
          'Make a product label easier to understand. &nbsp;&zwnj;&nbsp;&zwnj; '
          'Here is the real body text. Was this email useful? Useful &nbsp; Not useful';

      final clean = readableMailBody(raw);

      expect(clean, startsWith('Make a product label easier to understand.'));
      expect(clean, contains('Here is the real body text.'));
      expect(clean, isNot(contains('{')));
      expect(clean, isNot(contains('!important')));
      expect(clean, isNot(contains('bellwether')));
      expect(clean, isNot(contains('&zwnj;')));
      expect(clean, isNot(contains('&nbsp;')));
    });

    test('prose with a single brace is untouched (not CSS-heavy)', () {
      final clean = readableMailBody('Use {curly} sparingly in prose.');
      expect(clean, 'Use {curly} sparingly in prose.');
    });

    test('strips script blocks and inline tags', () {
      final clean = readableMailBody(
        '<script>alert(1)</script><p>Hello <b>world</b></p>',
      );
      expect(clean, 'Hello world');
    });

    test('decodes entities, named and numeric', () {
      final clean = readableMailBody(
        'Fish &amp; chips &mdash; &pound;5 &#8212; &#x2026; caf&eacute;',
      );
      expect(clean, 'Fish & chips — £5 — … café');
    });

    test('keeps link text plus URL, collapses whitespace', () {
      final clean = readableMailBody(
        '<p>See <a href="https://example.com/a">our guide</a>   now.</p>'
        '<p><a href="https://example.com/b">https://example.com/b</a></p>',
      );
      expect(
        clean,
        'See our guide (https://example.com/a) now.\n\nhttps://example.com/b',
      );
    });

    test('turns list items into bullet lines', () {
      final clean = readableMailBody('<ul><li>One</li><li>Two</li></ul>');
      expect(clean, contains('• One'));
      expect(clean, contains('• Two'));
    });

    test('plain text passes through cleaned', () {
      expect(
        readableMailBody('  Hello   there.  \n\n\nBye.  '),
        'Hello there.\n\nBye.',
      );
    });

    test('empty input stays empty', () {
      expect(readableMailBody(''), '');
      expect(readableMailBody('<style>.x{}</style>'), '');
    });
  });

  group('trimQuotedReply', () {
    test('cuts at On-wrote line, keeps main body', () {
      const clean =
          'Thanks!\n\nOn Mon, 1 Jan 2026 at 9:00 AM, Bob wrote:\n> old text';
      expect(trimQuotedReply(clean), 'Thanks!');
    });

    test('no quote marker returns input unchanged', () {
      expect(trimQuotedReply('Just this.'), 'Just this.');
    });
  });

  group('MailBodyView', () {
    testWidgets('renders cleaned text, never raw CSS', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildWafaDarkTheme(),
          home: const Scaffold(
            body: MailBodyView(
              rawBody:
                  '<style>.x{color:red!important}</style>'
                  '<p>Make a product label easier to understand.</p>',
            ),
          ),
        ),
      );

      expect(
        richTextContaining('Make a product label easier to understand.'),
        findsOneWidget,
      );
      expect(richTextContaining('color:red'), findsNothing);
      expect(richTextContaining('{'), findsNothing);
    });

    testWidgets('quoted reply hides behind a toggle', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildWafaDarkTheme(),
          home: const Scaffold(
            body: MailBodyView(
              rawBody:
                  'Sounds good.\n\n'
                  'On Tue, 2 Jan 2026 at 10:00, Ana wrote:\n'
                  'earlier message text',
            ),
          ),
        ),
      );

      expect(find.text('Show earlier messages'), findsOneWidget);
      expect(richTextContaining('earlier message text'), findsNothing);

      await tester.tap(find.text('Show earlier messages'));
      await tester.pump();
      expect(richTextContaining('earlier message text'), findsOneWidget);
    });

    testWidgets('empty body shows friendly fallback', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildWafaDarkTheme(),
          home: const Scaffold(
            body: MailBodyView(rawBody: '<style>.x{}</style>'),
          ),
        ),
      );

      expect(find.textContaining('no readable text'), findsOneWidget);
    });
  });
}
