/// The four top-level work portals of Wafa Architect AI (see my-dream.md §2.1).
enum PortalKind {
  /// Personal Productivity — Google Workspace connected tools + AI chat.
  productivity,

  /// Client Portal — managed client projects across every stack.
  client,

  /// Production Portal — own shipped apps (Play Store etc.).
  production,

  /// Freelance Portal — Upwork opportunity agent.
  freelance,
}

extension PortalKindLabels on PortalKind {
  String get label => switch (this) {
    PortalKind.productivity => 'Personal Productivity',
    PortalKind.client => 'Client Portal',
    PortalKind.production => 'Production Portal',
    PortalKind.freelance => 'Freelance Portal',
  };

  String get tagline => switch (this) {
    PortalKind.productivity =>
      'Google Workspace, tasks, notes, and your daily digest in one chat.',
    PortalKind.client =>
      'Client projects billed and built with the full multi-agent pipeline.',
    PortalKind.production =>
      'Your own shipped applications — launch, audit, and release.',
    PortalKind.freelance =>
      'Upwork opportunities matched to your stack, with drafted proposals.',
  };
}

/// Portal navigation state: which portal is active, and whether the
/// post-login portal switcher is showing instead of a portal body.
class PortalState {
  const PortalState({required this.activePortal, required this.showSwitcher});

  /// Default landing: the full coding shell in the Client portal.
  const PortalState.initial()
    : activePortal = PortalKind.client,
      showSwitcher = false;

  final PortalKind activePortal;
  final bool showSwitcher;

  PortalState copyWith({PortalKind? activePortal, bool? showSwitcher}) {
    return PortalState(
      activePortal: activePortal ?? this.activePortal,
      showSwitcher: showSwitcher ?? this.showSwitcher,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PortalState &&
      other.activePortal == activePortal &&
      other.showSwitcher == showSwitcher;

  @override
  int get hashCode => Object.hash(activePortal, showSwitcher);
}
