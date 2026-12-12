import 'package:wafa_architect_ai/core/error/either.dart';
import 'package:wafa_architect_ai/core/error/failures.dart';
import 'package:wafa_architect_ai/features/engine/domain/agent_repository.dart';
import 'package:wafa_architect_ai/features/workspace/domain/worktree_models.dart';
import 'package:wafa_architect_ai/features/workspace/domain/worktree_repository.dart';

/// Deterministic offline-first worktree repository for tests and mock sessions.
///
/// Keeps an in-memory worktree list so create/merge/remove flows mutate state
/// realistically without touching a real repository on disk.
class MockWorktreeRepository implements WorktreeRepository {
  MockWorktreeRepository({List<WorktreeInfo>? seed})
      : _worktrees = [...?seed];

  final List<WorktreeInfo> _worktrees;

  List<WorktreeInfo> get worktrees => List.unmodifiable(_worktrees);

  @override
  Future<Either<Failure, List<WorktreeInfo>>> listWorktrees(
    String projectPath, {
    AgentCancellationToken? cancelToken,
  }) async {
    _seedMain(projectPath);
    return Right(List.unmodifiable(_worktrees));
  }

  @override
  Future<Either<Failure, CreatedWorktree>> createWorktree({
    required String projectPath,
    required String featureName,
    required String baseBranch,
    AgentCancellationToken? cancelToken,
  }) async {
    _seedMain(projectPath);
    final branchName = 'feat/$featureName';
    final worktreePath = _worktreePathFor(projectPath, featureName);
    _worktrees.add(
      WorktreeInfo(
        worktreePath: worktreePath,
        branch: branchName,
        head: '0000000',
        isMain: false,
      ),
    );
    return Right(
      CreatedWorktree(
        worktreePath: worktreePath,
        branchName: branchName,
        baseBranch: baseBranch,
      ),
    );
  }

  @override
  Future<Either<Failure, MergedWorktree>> mergeWorktree({
    required String projectPath,
    required String worktreePath,
    required String branchName,
    required String targetBranch,
    bool deleteBranchAfterMerge = true,
    AgentCancellationToken? cancelToken,
  }) async {
    _worktrees.removeWhere((w) => w.worktreePath == worktreePath);
    return Right(
      MergedWorktree(mergedInto: targetBranch, removedWorktree: worktreePath),
    );
  }

  @override
  Future<Either<Failure, String>> removeWorktree({
    required String projectPath,
    required String worktreePath,
    AgentCancellationToken? cancelToken,
  }) async {
    _worktrees.removeWhere((w) => w.worktreePath == worktreePath);
    return Right(worktreePath);
  }

  void _seedMain(String projectPath) {
    if (_worktrees.any((w) => w.isMain)) return;
    _worktrees.insert(
      0,
      WorktreeInfo(
        worktreePath: projectPath,
        branch: 'main',
        head: '0000000',
        isMain: true,
      ),
    );
  }

  String _worktreePathFor(String projectPath, String featureName) {
    final slash = projectPath.lastIndexOf('/');
    if (slash <= 0) return '$projectPath/.worktrees/$featureName';
    final parent = projectPath.substring(0, slash);
    final name = projectPath.substring(slash + 1);
    return '$parent/.$name-worktrees/$featureName';
  }
}
