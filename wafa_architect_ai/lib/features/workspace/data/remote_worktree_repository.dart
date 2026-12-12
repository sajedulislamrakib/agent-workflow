import 'package:dio/dio.dart';

import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/cancel_token_binder.dart';
import '../../../core/network/dio_failure_mapper.dart';
import '../../../core/network/json_parsing.dart';
import '../../engine/domain/agent_repository.dart';
import '../domain/worktree_models.dart';
import '../domain/worktree_repository.dart';

/// `Dio`-backed [WorktreeRepository] for the `/api/worktrees` contract.
class RemoteWorktreeRepository implements WorktreeRepository {
  RemoteWorktreeRepository({required this._dio});

  final Dio _dio;

  CancelToken? _token(AgentCancellationToken? handle) =>
      bindCancelToken(handle, reason: 'Worktree operation stopped');

  @override
  Future<Either<Failure, List<WorktreeInfo>>> listWorktrees(
    String projectPath, {
    AgentCancellationToken? cancelToken,
  }) async {
    if (!WorktreePaths.isSafeAbsolute(projectPath)) {
      return const Left(
        ParseFailure(message: 'Rejected unsafe project path', code: 'UNSAFE_PATH'),
      );
    }
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.worktrees,
        queryParameters: {ApiEndpoints.keyRoot: projectPath},
        cancelToken: _token(cancelToken),
      );
      final body = asJsonMap(response.data);
      if (response.statusCode != 200 || body == null) {
        return Left(
          ServerFailure(
            message: 'Worktrees returned HTTP ${response.statusCode}',
            statusCode: response.statusCode,
          ),
        );
      }
      final worktrees = <WorktreeInfo>[];
      for (final map
          in asObjectList(body[ApiEndpoints.keyWorktrees], (m) => m)) {
        final path = asString(map[ApiEndpoints.keyWorktreePath]);
        if (path.isEmpty) continue;
        worktrees.add(
          WorktreeInfo(
            worktreePath: path,
            branch: asString(map[ApiEndpoints.keyBranch]),
            head: asString(map[ApiEndpoints.keyHead]),
            isMain: asBool(map[ApiEndpoints.keyIsMain]),
          ),
        );
      }
      return Right(worktrees);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'WORKTREES_LIST'));
    }
  }

  @override
  Future<Either<Failure, CreatedWorktree>> createWorktree({
    required String projectPath,
    required String featureName,
    required String baseBranch,
    AgentCancellationToken? cancelToken,
  }) async {
    if (!WorktreePaths.isSafeAbsolute(projectPath)) {
      return const Left(
        ParseFailure(message: 'Rejected unsafe project path', code: 'UNSAFE_PATH'),
      );
    }
    if (!WorktreePaths.isSafeFeatureSlug(featureName)) {
      return const Left(
        ParseFailure(
          message: 'Feature name must be a simple slug (no paths or "..")',
          code: 'UNSAFE_FEATURE_NAME',
        ),
      );
    }
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.worktrees,
        data: {
          ApiEndpoints.keyProjectPath: projectPath,
          ApiEndpoints.keyFeatureName: featureName,
          ApiEndpoints.keyBaseBranch: baseBranch,
        },
        cancelToken: _token(cancelToken),
      );
      final body = asJsonMap(response.data);
      if (response.statusCode != 200 || body == null) {
        return Left(
          ServerFailure(
            message: 'Worktree creation returned HTTP ${response.statusCode}',
            statusCode: response.statusCode,
          ),
        );
      }
      return Right(
        CreatedWorktree(
          worktreePath: asString(body[ApiEndpoints.keyWorktreePath]),
          branchName: body[ApiEndpoints.keyBranchName] == null
              ? 'feat/$featureName'
              : asString(body[ApiEndpoints.keyBranchName]),
          baseBranch: body[ApiEndpoints.keyBaseBranch] == null
              ? baseBranch
              : asString(body[ApiEndpoints.keyBaseBranch]),
        ),
      );
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'WORKTREE_CREATE'));
    }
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
    if (!WorktreePaths.isSafeAbsolute(projectPath) ||
        !WorktreePaths.isSafeAbsolute(worktreePath)) {
      return const Left(
        ParseFailure(message: 'Rejected unsafe worktree path', code: 'UNSAFE_PATH'),
      );
    }
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.worktreesMerge,
        data: {
          ApiEndpoints.keyProjectPath: projectPath,
          ApiEndpoints.keyWorktreePath: worktreePath,
          ApiEndpoints.keyBranchName: branchName,
          ApiEndpoints.keyTargetBranch: targetBranch,
          ApiEndpoints.keyDeleteBranchAfterMerge: deleteBranchAfterMerge,
        },
        cancelToken: _token(cancelToken),
      );
      final body = asJsonMap(response.data);
      if (response.statusCode != 200 || body == null) {
        return Left(
          ServerFailure(
            message: 'Worktree merge returned HTTP ${response.statusCode}',
            statusCode: response.statusCode,
          ),
        );
      }
      return Right(
        MergedWorktree(
          mergedInto: body[ApiEndpoints.keyMergedInto] == null
              ? targetBranch
              : asString(body[ApiEndpoints.keyMergedInto]),
          removedWorktree: body[ApiEndpoints.keyRemovedWorktree] == null
              ? worktreePath
              : asString(body[ApiEndpoints.keyRemovedWorktree]),
        ),
      );
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'WORKTREE_MERGE'));
    }
  }

  @override
  Future<Either<Failure, String>> removeWorktree({
    required String projectPath,
    required String worktreePath,
    AgentCancellationToken? cancelToken,
  }) async {
    if (!WorktreePaths.isSafeAbsolute(projectPath) ||
        !WorktreePaths.isSafeAbsolute(worktreePath)) {
      return const Left(
        ParseFailure(message: 'Rejected unsafe worktree path', code: 'UNSAFE_PATH'),
      );
    }
    try {
      final response = await _dio.delete<dynamic>(
        ApiEndpoints.worktrees,
        data: {
          ApiEndpoints.keyProjectPath: projectPath,
          ApiEndpoints.keyWorktreePath: worktreePath,
        },
        cancelToken: _token(cancelToken),
      );
      final body = asJsonMap(response.data);
      if (response.statusCode != 200 || body == null) {
        return Left(
          ServerFailure(
            message: 'Worktree removal returned HTTP ${response.statusCode}',
            statusCode: response.statusCode,
          ),
        );
      }
      return Right(
        body[ApiEndpoints.keyRemovedWorktree] == null
            ? worktreePath
            : asString(body[ApiEndpoints.keyRemovedWorktree]),
      );
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'WORKTREE_REMOVE'));
    }
  }
}