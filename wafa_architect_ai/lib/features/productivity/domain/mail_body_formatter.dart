/// Converts a raw email body (which often arrives as HTML markup, CSS,
/// or entity-encoded text) into clean, readable plain text.
///
/// Steps, in order:
/// 1. Drop `<style>`/`<script>` blocks entirely, plus bare CSS runs
///    (some servers strip the tags but leave the CSS as text — that
///    exact shape caused the CSS dump in the UI).
/// 2. Turn block-level closings (`</p>`, `</div>`, `</tr>`, headings,
///    `<br>`) into newlines; `<li>` into a "• " bullet line.
/// 3. Keep link URLs visible: `<a href="U">T</a>` → `T (U)` when the
///    text differs from the URL; plain `<a>U</a>` → `U`.
/// 4. Strip every remaining tag; decode HTML entities (named + numeric).
/// 5. Collapse whitespace runs and 3+ blank lines. Quoted-reply tails
///    are kept (callers may collapse them via [trimQuotedReply]).
String readableMailBody(String raw) {
  var text = raw;

  // 1. Code blocks are never prose.
  text = text.replaceAll(
    RegExp(
      r'<\s*(style|script)\b[^>]*>.*?</\s*\1\s*>',
      caseSensitive: false,
      dotAll: true,
    ),
    ' ',
  );
  // Self-closing leftovers of the same elements.
  text = text.replaceAll(
    RegExp(r'<\s*(style|script)\b[^>]*>', caseSensitive: false),
    ' ',
  );

  // 1b. Bare CSS runs with no tags left: "selector { prop:value; } ..."
  // Drop every balanced {...} chunk, then any "selector;" lines that
  // are clearly declarations. Prose has almost no braces, so this is
  // safe; a message whose text is mostly braces yields prose only.
  text = _stripBareCss(text);

  // 2. Structure → whitespace.
  text = text.replaceAll(RegExp(r'<\s*br\b[^>]*>', caseSensitive: false), '\n');
  text = text.replaceAll(
    RegExp(r'<\s*li\b[^>]*>', caseSensitive: false),
    '\n• ',
  );
  text = text.replaceAll(
    RegExp(
      r'</\s*(p|div|tr|h[1-6]|li|blockquote|section|article|header|footer)\s*>',
      caseSensitive: false,
    ),
    '\n\n',
  );
  text = text.replaceAll(RegExp(r'<\s*td\b[^>]*>', caseSensitive: false), ' ');

  // 3. Links stay readable (and their URLs stay reachable/copyable).
  text = text.replaceAllMapped(
    RegExp(
      r'<a\b[^>]*href\s*=\s*"([^"]*)"[^>]*>(.*?)</a\s*>',
      caseSensitive: false,
      dotAll: true,
    ),
    (m) {
      final href = m.group(1)!.trim();
      final label = m.group(2)!.replaceAll(RegExp(r'<[^>]*>'), '').trim();
      if (href.isEmpty || href == label) return label;
      if (href.startsWith('mailto:')) {
        return label.isEmpty ? href.substring(7) : label;
      }
      return label.isEmpty ? href : '$label ($href)';
    },
  );

  // 4. Strip tags, decode entities.
  text = text.replaceAll(RegExp(r'<[^>]*>'), ' ');
  text = _decodeEntities(text);

  // 5. Tidy whitespace (per line), collapse blank-line runs, trim ends.
  // Zero-width joiners and &nbsp; padding decodes to long space runs;
  // the per-line collapse below normalizes them away.
  final lines = text
      .split('\n')
      .map(
        (line) => line
            .replaceAll(RegExp(r'[​-‍﻿⁠\u00a0]+'), ' ')
            .replaceAll(RegExp(r'[ \t]+'), ' ')
            .trim(),
      )
      .join('\n');
  return lines.replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
}

/// Removes bare CSS (no `<style>` tags). Two shapes occur in practice:
/// (a) a contiguous CSS prefix (style block that came before the body,
/// tags already stripped) — cut through the last `}`; the prose tail
/// has no braces. (b) interleaved blocks — remove balanced {...}
/// chunks and leftover declaration fragments. Only runs when the text
/// actually looks CSS-heavy, so normal prose is untouched.
String _stripBareCss(String text) {
  final looksCss =
      text.contains('{') &&
      (text.contains('!important') ||
          text.contains('@media') ||
          RegExp(r'[.#][\w-]+\s*\{').hasMatch(text));
  if (!looksCss) return text;

  // Shape (a): everything through the last } is stylesheet; prose follows.
  final lastBrace = text.lastIndexOf('}');
  if (lastBrace > 0 && !text.substring(lastBrace).contains('{')) {
    final tail = text.substring(lastBrace + 1);
    if (tail.trim().length >= 20) return tail;
  }

  // Shape (b): remove balanced blocks, then declaration fragments.
  var out = text;
  var depth = 0;
  final kept = StringBuffer();
  for (var i = 0; i < out.length; i++) {
    final ch = out[i];
    if (ch == '{') {
      depth++;
    } else if (ch == '}') {
      if (depth > 0) depth--;
    } else if (depth == 0) {
      kept.write(ch);
    }
  }
  out = kept.toString();
  out = out.replaceAll(RegExp(r'[A-Za-z-]+\s*:\s*[^;{}]+;'), ' ');
  out = out.replaceAll('{', ' ').replaceAll('}', ' ');
  return out;
}

/// Trims a quoted-reply tail from already-cleaned text: everything from
/// the first "On … wrote:" line onward, when such a line exists.
String trimQuotedReply(String clean) {
  final lines = clean.split('\n');
  final index = lines.indexWhere(
    (line) => RegExp(r'^On .{0,80}wrote:\s*$').hasMatch(line),
  );
  if (index <= 0) return clean;
  return lines.sublist(0, index).join('\n').trim();
}

String _decodeEntities(String text) {
  const named = <String, String>{
    'amp': '&',
    'lt': '<',
    'gt': '>',
    'quot': '"',
    'apos': "'",
    'nbsp': ' ',
    'zwnj': '',
    'copy': '©',
    'reg': '®',
    'trade': '™',
    'mdash': '—',
    'ndash': '–',
    'hellip': '…',
    'lsquo': '‘',
    'rsquo': '’',
    'ldquo': '“',
    'rdquo': '”',
    'laquo': '«',
    'raquo': '»',
    'bull': '•',
    'middot': '·',
    'deg': '°',
    'times': '×',
    'plusmn': '±',
    'frac12': '½',
    'frac14': '¼',
    'frac34': '¾',
    'sup1': '¹',
    'sup2': '²',
    'sup3': '³',
    'pound': '£',
    'euro': '€',
    'yen': '¥',
    'cent': '¢',
    'sect': '§',
    'para': '¶',
    'micro': 'µ',
    'iexcl': '¡',
    'iquest': '¿',
    'szlig': 'ß',
    'agrave': 'à',
    'aacute': 'á',
    'acirc': 'â',
    'atilde': 'ã',
    'auml': 'ä',
    'aring': 'å',
    'aelig': 'æ',
    'ccedil': 'ç',
    'egrave': 'è',
    'eacute': 'é',
    'ecirc': 'ê',
    'euml': 'ë',
    'igrave': 'ì',
    'iacute': 'í',
    'icirc': 'î',
    'iuml': 'ï',
    'ntilde': 'ñ',
    'ograve': 'ò',
    'oacute': 'ó',
    'ocirc': 'ô',
    'otilde': 'õ',
    'ouml': 'ö',
    'oslash': 'ø',
    'ugrave': 'ù',
    'uacute': 'ú',
    'ucirc': 'û',
    'uuml': 'ü',
    'yacute': 'ý',
    'yuml': 'ÿ',
    'Agrave': 'À',
    'Aacute': 'Á',
    'Acirc': 'Â',
    'Atilde': 'Ã',
    'Auml': 'Ä',
    'Aring': 'Å',
    'AElig': 'Æ',
    'Ccedil': 'Ç',
    'Egrave': 'È',
    'Eacute': 'É',
    'Ecirc': 'Ê',
    'Euml': 'Ë',
    'Igrave': 'Ì',
    'Iacute': 'Í',
    'Icirc': 'Î',
    'Iuml': 'Ï',
    'Ntilde': 'Ñ',
    'Ograve': 'Ò',
    'Oacute': 'Ó',
    'Ocirc': 'Ô',
    'Otilde': 'Õ',
    'Ouml': 'Ö',
    'Oslash': 'Ø',
    'Ugrave': 'Ù',
    'Uacute': 'Ú',
    'Ucirc': 'Û',
    'Uuml': 'Ü',
    'Yacute': 'Ý',
    'alpha': 'α',
    'beta': 'β',
    'gamma': 'γ',
    'delta': 'δ',
    'epsilon': 'ε',
    'lambda': 'λ',
    'mu': 'μ',
    'pi': 'π',
    'sigma': 'σ',
    'tau': 'τ',
    'omega': 'ω',
    'Alpha': 'Α',
    'Beta': 'Β',
    'Gamma': 'Γ',
    'Delta': 'Δ',
    'Sigma': 'Σ',
    'Omega': 'Ω',
    'larr': '←',
    'uarr': '↑',
    'rarr': '→',
    'darr': '↓',
    'harr': '↔',
    'minus': '−',
    'lowast': '∗',
    'radic': '√',
    'infin': '∞',
    'cap': '∩',
    'cup': '∪',
    'ne': '≠',
    'equiv': '≡',
    'le': '≤',
    'ge': '≥',
    'sub': '⊂',
    'sup': '⊃',
    'nsub': '⊄',
    'sube': '⊆',
    'supe': '⊇',
    'oplus': '⊕',
    'otimes': '⊗',
    'perp': '⊥',
    'sdot': '⋅',
    'check': '✓',
    'cross': '✗',
    'star': '★',
    'starf': '★',
  };

  return text.replaceAllMapped(
    RegExp(r'&(#(?:x|X)?[0-9a-fA-F]+|[A-Za-z][A-Za-z0-9]*);'),
    (match) {
      final entity = match.group(1)!;
      if (entity.startsWith('#')) {
        final hex = entity.length > 1 && (entity[1] == 'x' || entity[1] == 'X');
        final digits = hex ? entity.substring(2) : entity.substring(1);
        final code = int.tryParse(digits, radix: hex ? 16 : 10);
        if (code == null || code <= 0 || code > 0x10FFFF) {
          return match.group(0)!;
        }
        if (code == 160) return ' ';
        return String.fromCharCode(code);
      }
      return named[entity] ?? match.group(0)!;
    },
  );
}
