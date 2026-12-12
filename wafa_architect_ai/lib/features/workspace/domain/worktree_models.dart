import 'package:flutter/foundation.dart';

/// An active Git worktree belonging to the active project repository.
///
/// Mirrors a single entry of `GET /api/worktrees?root=...`.
@immutable
class WorktreeInfo {
  const WorktreeInfo({
    required this.worktreePath,
    required this.branch,
    required this.head,
    required this.isMain,
  });

  final String worktreePath;
  final String branch;
  final String head;
  final bool isMain;

  /// Short commit hash (7 chars) or an empty string when unknown.
  String get shortHead => head.length > 7 ? head.substring(0, 7) : head;

  /// Human label for the branch, falling back to the directory name.
  String get branchLabel {
    if (branch.isNotEmpty) return branch;
    final segments =
        worktreePath.split('/').where((s) => s.isNotEmpty).toList(growable: false);
    return segments.isEmpty ? worktreePath : segments.last;
  }
}

/// Result of `POST /api/worktrees` (create isolated feature worktree).
@immutable
class CreatedWorktree {
  const CreatedWorktree({
    required this.worktreePath,
    required this.branchName,
    required this.baseBranch,
  });

  final String worktreePath;
  final String branchName;
  final String baseBranch;
}

/// Result of `POST /api/worktrees/merge` (merge & cleanup).
@immutable
class MergedWorktree {
  const MergedWorktree({
    required this.mergedInto,
    required this.removedWorktree,
  });

  final String mergedInto;
  final String removedWorktree;
}

/// Path-safety helpers for worktree paths and feature slugs.
///
/// Worktree paths arrive from AI `manage_git_worktree` events and UI actions,
/// so they are canonicalized and verified before any disk/HTTP operation.
abstract final class WorktreePaths {
  /// Rejects empty paths, null bytes, relative paths, and `..` traversal.
  static bool isSafeAbsolute(String path) {
    final trimmed = path.trim();
    if (trimmed.isEmpty || trimmed.contains('\u0000')) return false;
    final normalized = trimmed.replaceAll('\\', '/');
    if (!normalized.startsWith('/')) return false;
    return !normalized.split('/').contains('..');
  }

  /// Rejects empty feature slugs and any path separators or `..` escapes.
  static bool isSafeFeatureSlug(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.contains('\u0000')) return false;
    if (trimmed.contains('/') || trimmed.contains('\\')) return false;
    return !trimmed.split(RegExp(r'[\\/]')).contains('..');
  }
}
