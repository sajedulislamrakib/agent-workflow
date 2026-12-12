import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// macOS desktop process helpers for Finder reveal, VS Code launch, and clipboard.
abstract final class MacOsActions {
  static Future<void> copyToClipboard(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
  }

  /// Reveals [path] in macOS Finder if it exists on disk.
  /// Returns `true` if Finder was invoked, `false` if path is virtual/missing.
  static Future<bool> revealInFinder(String path) async {
    if (kIsWeb || !Platform.isMacOS) return false;
    final expanded = _expandHome(path);
    final exists =
        File(expanded).existsSync() || Directory(expanded).existsSync();
    if (!exists) return false;
    try {
      final result = await Process.run('open', ['-R', expanded]);
      return result.exitCode == 0;
    } catch (_) {
      return false;
    }
  }

  /// Opens [path] in Visual Studio Code if present on disk.
  static Future<bool> openInVsCode(String path) async {
    if (kIsWeb || !Platform.isMacOS) return false;
    final expanded = _expandHome(path);
    final exists =
        File(expanded).existsSync() || Directory(expanded).existsSync();
    if (!exists) return false;
    try {
      final res = await Process.run('open', [
        '-a',
        'Visual Studio Code',
        expanded,
      ]);
      return res.exitCode == 0;
    } catch (_) {
      return false;
    }
  }

  static String _expandHome(String path) {
    if (path.startsWith('~/')) {
      final home = Platform.environment['HOME'];
      if (home != null && home.isNotEmpty) {
        return '$home/${path.substring(2)}';
      }
    }
    return path;
  }
}
