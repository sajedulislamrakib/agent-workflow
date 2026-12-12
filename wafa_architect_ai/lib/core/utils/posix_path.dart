import 'dart:io';

import 'package:flutter/foundation.dart';

/// Shortens an absolute POSIX path for a status pill, collapsing the user's
/// home directory to `~` and eliding intermediate segments.
///
/// `~/Developer/Company/sanchay` -> `~/…/Company/sanchay`
/// `/Users/me/Developer/Company/sanchay` -> `…/Company/sanchay` (no HOME match)
/// Returns true when [path] is a relative path that cannot escape a workspace
/// root: non-empty, not absolute, and free of `..` traversal segments.
bool isSafeRelativePath(String path) {
  if (path.isEmpty || path.startsWith('/')) return false;
  return !path.split('/').contains('..');
}

String truncatePosixPath(String path, {int tailSegments = 2}) {
  if (path.trim().isEmpty) return path;

  var display = path;
  if (!kIsWeb) {
    final home = Platform.environment['HOME'];
    if (home != null && home.isNotEmpty) {
      if (path == home) return '~';
      if (path.startsWith('$home/')) {
        display = '~${path.substring(home.length)}';
      }
    }
  }

  final segments = display.split('/').where((s) => s.isNotEmpty).toList();
  final isHomeRelative = display.startsWith('~');
  final prefixCount = isHomeRelative ? 1 : 0;
  if (segments.length <= prefixCount + tailSegments) return display;

  final tail = segments.sublist(segments.length - tailSegments).join('/');
  return isHomeRelative ? '~/…/$tail' : '…/$tail';
}
