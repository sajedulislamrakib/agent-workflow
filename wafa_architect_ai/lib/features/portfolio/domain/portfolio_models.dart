/// One registered project in the portfolio hub (Client / Company / Hobby…).
class PortfolioProject {
  const PortfolioProject({
    required this.id,
    required this.name,
    required this.category,
    required this.path,
    this.stack,
    this.description,
    this.lastOpenedAt,
  });

  final String id;
  final String name;
  final String category;
  final String path;
  final String? stack;
  final String? description;
  final DateTime? lastOpenedAt;
}

/// Draft for registering a new portfolio project.
class PortfolioProjectDraft {
  const PortfolioProjectDraft({
    required this.name,
    required this.category,
    required this.path,
    this.stack,
    this.description,
    this.createDirectory = false,
  });

  final String name;
  final String category;
  final String path;
  final String? stack;
  final String? description;
  final bool createDirectory;
}
