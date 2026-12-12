import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import 'portfolio_models.dart';

/// Portfolio project registry contract (`/api/portfolio/projects*`).
abstract class PortfolioRepository {
  /// Lists registered projects and known categories.
  Future<Either<Failure, ({List<String> categories, List<PortfolioProject> projects})>>
  listProjects();

  /// Registers (or updates) a project. Metadata only — never deletes files.
  Future<Either<Failure, PortfolioProject>> addProject(PortfolioProjectDraft draft);

  /// Deregisters a project from the hub (metadata only).
  Future<Either<Failure, Unit>> removeProject(String id);

  /// Launches the agent on a project (sets activeProjectPath, lastOpenedAt).
  Future<Either<Failure, Unit>> launchProject(
    String id, {
    required String sessionId,
    required String mode,
    String? prompt,
  });
}
