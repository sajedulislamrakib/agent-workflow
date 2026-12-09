import 'workspace_models.dart';

/// Interface for reading and watching workspaces under `workspaces/`.
abstract interface class WorkspaceRepository {
  Future<List<WorkspaceProject>> loadWorkspaces();

  Future<String?> readFileContent(WorkspaceProject workspace, String filePath);

  /// Emits whenever files inside the watched workspace root change on disk.
  Stream<void> watchChanges();
}
