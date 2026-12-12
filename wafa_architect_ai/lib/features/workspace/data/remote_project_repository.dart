import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;

import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/json_parsing.dart';
import '../../../core/network/dio_failure_mapper.dart';
import '../domain/project_repository.dart';
import '../domain/workspace_models.dart';

/// `Dio`-backed [ProjectRepository] for the global `/api/project/*` contract.
class RemoteProjectRepository implements ProjectRepository {
  RemoteProjectRepository({required this._dio});

  final Dio _dio;

  @override
  Future<Either<Failure, ProjectTree>> openProject({
    required String sessionId,
    required String projectPath,
    bool createIfMissing = false,
  }) async {
    if (projectPath.trim().isEmpty) {
      return const Left(
        ParseFailure(message: 'Project path must not be empty', code: 'BAD_PATH'),
      );
    }
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.projectOpen,
        data: {
          ApiEndpoints.keySessionId: sessionId,
          ApiEndpoints.keyProjectPath: projectPath,
          ApiEndpoints.keyCreateIfMissing: createIfMissing,
        },
      );
      return _parseProjectTree(
        response,
        fallbackPath: projectPath,
      );
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'PROJECT_OPEN'));
    }
  }

  @override
  Future<Either<Failure, ProjectTree>> loadProjectTree(String rootPath) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.projectTree,
        queryParameters: {ApiEndpoints.keyRoot: rootPath},
      );
      return _parseProjectTree(response, fallbackPath: rootPath);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'PROJECT_TREE'));
    }
  }

  @override
  Future<Either<Failure, String>> readProjectFile(
    String rootPath,
    String relativePath,
  ) async {
    if (!_isSafeRelativePath(relativePath)) {
      return const Left(
        ParseFailure(
          message: 'Rejected unsafe file path (path traversal guard)',
          code: 'UNSAFE_PATH',
        ),
      );
    }
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.projectFile,
        queryParameters: {
          ApiEndpoints.keyRoot: rootPath,
          ApiEndpoints.keyPath: relativePath,
        },
      );
      final body = asJsonMap(response.data);
      if (response.statusCode != 200 || body == null) {
        return Left(
          ServerFailure(
            message: 'Project file returned HTTP ${response.statusCode}',
            statusCode: response.statusCode,
          ),
        );
      }
      final content = body[ApiEndpoints.keyContent];
      if (content is String) return Right(content);
      return const Right('');
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'PROJECT_FILE'));
    }
  }

  @override
  Future<Either<Failure, ProjectBackendInfo>> loadBackendInfo(
    String rootPath,
  ) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.projectBackendInfo,
        queryParameters: {ApiEndpoints.keyRoot: rootPath},
      );
      final body = asJsonMap(response.data);
      if (response.statusCode != 200 || body == null) {
        return Left(
          ServerFailure(
            message: 'Backend info returned HTTP ${response.statusCode}',
            statusCode: response.statusCode,
          ),
        );
      }
      final raw =
          body['detectedBackends'];
      final backends = <DetectedBackend>[];
      if (raw is List) {
        for (final item in raw) {
          final map = asJsonMap(item);
          if (map == null) continue;
          backends.add(
            DetectedBackend(
              type: (map['type'] as String?) ?? 'custom-api',
              framework: (map['framework'] as String?) ?? '',
              endpoint: map['endpoint'] as String?,
              envKeysFound:
                  (map['envKeysFound'] as List?)?.whereType<String>().toList(
                        growable: false,
                      ) ??
                      const [],
              hasLiveReadAccess: map['hasLiveReadAccess'] == true,
            ),
          );
        }
      }
      return Right(
        ProjectBackendInfo(
          activeProjectPath:
              (body[ApiEndpoints.keyActiveProjectPath] as String?) ?? rootPath,
          detectedBackends: backends,
        ),
      );
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'BACKEND_INFO'));
    }
  }

  Either<Failure, ProjectTree> _parseProjectTree(
    Response<dynamic> response, {
    required String fallbackPath,
  }) {
    final body = asJsonMap(response.data);
    if (response.statusCode != 200 || body == null) {
      return Left(
        ServerFailure(
          message: 'Project request returned HTTP ${response.statusCode}',
          statusCode: response.statusCode,
        ),
      );
    }
    final files =
        (body[ApiEndpoints.keyFiles] as List?)?.whereType<String>().toList(
              growable: false,
            ) ??
            const <String>[];
    final activePath =
        (body[ApiEndpoints.keyActiveProjectPath] as String?) ?? fallbackPath;
    return Right(ProjectTree(activeProjectPath: activePath, files: files));
  }


  bool _isSafeRelativePath(String path) {
    if (!WorkspaceTreeUtils.isSafeRelativePath(path)) return false;
    final normalized = p.normalize(path).replaceAll('\\', '/');
    return !p.isAbsolute(normalized) && !normalized.startsWith('..');
  }
}