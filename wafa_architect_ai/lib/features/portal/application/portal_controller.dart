import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/portal_models.dart';

/// Owns portal navigation: the active portal and switcher visibility.
///
/// Pure UI routing state (one owner: PortalController, AGENTS.md §10).
/// Persisted nothing — the app always boots into the Client portal shell.
class PortalController extends Notifier<PortalState> {
  @override
  PortalState build() => const PortalState.initial();

  /// Opens [kind] and hides the switcher.
  void selectPortal(PortalKind kind) {
    state = state.copyWith(activePortal: kind, showSwitcher: false);
  }

  /// Shows the portal switcher (post-login grid).
  void showSwitcher() => state = state.copyWith(showSwitcher: true);
}

/// Active portal + switcher visibility.
final portalControllerProvider =
    NotifierProvider<PortalController, PortalState>(PortalController.new);
