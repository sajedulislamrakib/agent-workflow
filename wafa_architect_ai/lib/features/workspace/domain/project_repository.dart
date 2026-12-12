import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import 'workspace_models.dart';

/// Global project workspace contract backed by `/api/project/*`.
///
/// All methods return [Either] so `data/` owns every `DioException` and JSON
/// mapping; `domain/` and `presentation/` stay free of `package:dio`.
abstract interface class ProjectRepository {
  /// `POST /api/project/open` — open or initialize an arbitrary absolute path.
  Future<Either<Failure, ProjectTree>> openProject({
    required String sessionId,
    required String projectPath,
    bool createIfMissing = false,
  });

  /// `GET /api/project/tree?root=...` — hierarchical file list for the path.
  Future<Either<Failure, ProjectTree>> loadProjectTree(String rootPath);

  /// `GET /api/project/file?root=...&path=...` — single file content.
  Future<Either<Failure, String>> readProjectFile(
    String rootPath,
    String relativePath,
  );

  /// `GET /api/project/backend-info?root=...` — detected backend stack.
  Future<Either<Failure, ProjectBackendInfo>> loadBackendInfo(String rootPath);
}