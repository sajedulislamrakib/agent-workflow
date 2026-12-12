import 'package:flutter/material.dart';

import '../../shell/presentation/settings_screen.dart';
import '../../shell/presentation/wafa_shell_screen.dart';
import '../domain/portal_models.dart';
import 'portal_switcher_screen.dart';

/// A coding portal body: portal strip over the shared three-pane shell.
/// The shell's left rail carries a Chat | Projects tab (category filtered
/// by portal kind) — no footer strip steals workspace height.
class CodingPortalScreen extends StatelessWidget {
  const CodingPortalScreen({super.key, required this.kind});

  final PortalKind kind;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        PortalStrip(
          onOpenSettings: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SettingsScreen(onClose: () {}),
              ),
            );
          },
        ),
        Expanded(
          child: WafaShellScreen(
            portfolioCategory:
                kind == PortalKind.production ? 'Company' : 'Client',
          ),
        ),
      ],
    );
  }
}
