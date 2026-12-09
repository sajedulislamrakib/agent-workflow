import 'package:flutter/material.dart';

/// Accessible tooltip wrapper supporting an optional macOS shortcut suffix.
class WafaTooltip extends StatelessWidget {
  const WafaTooltip({
    super.key,
    required this.message,
    this.shortcut,
    required this.child,
  });

  final String? message;
  final String? shortcut;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final resolved = switch ((message, shortcut)) {
      (final String m, final String s) when m.isNotEmpty && s.isNotEmpty =>
        '$m ($s)',
      (final String m, _) when m.isNotEmpty => m,
      (_, final String s) when s.isNotEmpty => s,
      _ => null,
    };

    if (resolved == null) return child;
    return Tooltip(message: resolved, child: child);
  }
}
