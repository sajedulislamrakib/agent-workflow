import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import '../../engine/domain/agent_repository.dart';
import 'worktree_models.dart';

/// Git worktree isolation contract backed by `/api/worktrees`.
///
/// Every method returns [Either] so `data/` owns all `DioException` and JSON
/// mapping; `domain/` and `presentation/` stay free of `package:dio`.
/// Long-running operations accept a pure-Dart [AgentCancellationToken] which is
/// bridged to Dio's `CancelToken` inside `data/`.
abstract interface class WorktreeRepository {
  /// `GET /api/worktrees?root=...` — list active worktrees for a repository.
  Future<Either<Failure, List<WorktreeInfo>>> listWorktrees(
    String projectPath, {
    AgentCancellationToken? cancelToken,
  });

  /// `POST /api/worktrees` — create an isolated feature worktree.
  Future<Either<Failure, CreatedWorktree>> createWorktree({
    required String projectPath,
    required String featureName,
    required String baseBranch,
    AgentCancellationToken? cancelToken,
  });

  /// `POST /api/worktrees/merge` — merge a feature branch and clean up.
  Future<Either<Failure, MergedWorktree>> mergeWorktree({
    required String projectPath,
    required String worktreePath,
    required String branchName,
    required String targetBranch,
    bool deleteBranchAfterMerge = true,
    AgentCancellationToken? cancelToken,
  });

  /// `DELETE /api/worktrees` — discard a worktree without merging.
  Future<Either<Failure, String>> removeWorktree({
    required String projectPath,
    required String worktreePath,
    AgentCancellationToken? cancelToken,
  });
}
