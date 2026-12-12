import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../freelance/presentation/freelance_screen.dart';
import '../../productivity/presentation/productivity_screen.dart';
import '../application/portal_controller.dart';
import '../domain/portal_models.dart';
import 'coding_portal_screen.dart';
import 'portal_switcher_screen.dart';

/// App body below the auth gate: shows the portal switcher when requested,
/// otherwise the active portal. The two coding portals (Client, Production)
/// live in an IndexedStack so each shell keeps its split/session state
/// alive across switches; Productivity and Freelance render on demand.
class PortalRoot extends ConsumerWidget {
  const PortalRoot({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final portal = ref.watch(portalControllerProvider);

    if (portal.showSwitcher) {
      return const PortalSwitcherScreen();
    }

    return switch (portal.activePortal) {
      PortalKind.productivity => const ProductivityScreen(),
      PortalKind.freelance => const FreelanceScreen(),
      PortalKind.client || PortalKind.production => IndexedStack(
        index: portal.activePortal == PortalKind.production ? 1 : 0,
        children: const [
          CodingPortalScreen(kind: PortalKind.client),
          CodingPortalScreen(
            kind: PortalKind.production,
            key: ValueKey<String>('production'),
          ),
        ],
      ),
    };
  }
}
