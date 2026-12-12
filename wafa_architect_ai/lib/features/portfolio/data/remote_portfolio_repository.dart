import 'package:dio/dio.dart';

import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_failure_mapper.dart';
import '../../../core/network/json_parsing.dart';
import '../domain/portfolio_models.dart';
import '../domain/portfolio_repository.dart';

/// `Dio`-backed [PortfolioRepository] for `/api/portfolio/projects*`.
class RemotePortfolioRepository implements PortfolioRepository {
  RemotePortfolioRepository({required this._dio});

  final Dio _dio;

  @override
  Future<Either<Failure, ({List<String> categories, List<PortfolioProject> projects})>>
  listProjects() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.portfolioProjects);
      final json = asJsonMapOrEmpty(response.data);
      final categoriesRaw = json[ApiEndpoints.keyCategories];
      final projectsRaw = json[ApiEndpoints.keyProjects];
      final categories = categoriesRaw is List
          ? categoriesRaw.whereType<String>().toList()
          : const <String>[];
      final projects = projectsRaw is List
          ? projectsRaw
                .whereType<Map>()
                .map((m) => _projectFromJson(m.cast<dynamic, dynamic>()))
                .whereType<PortfolioProject>()
                .toList()
          : const <PortfolioProject>[];
      return Right((categories: categories, projects: projects));
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, PortfolioProject>> addProject(PortfolioProjectDraft draft) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.portfolioProjects,
        data: {
          ApiEndpoints.keyName: draft.name,
          ApiEndpoints.keyCategory: draft.category,
          ApiEndpoints.keyProjectPath: draft.path,
          if (draft.stack != null) ApiEndpoints.keyStack: draft.stack,
          if (draft.description != null)
            ApiEndpoints.keyDescription: draft.description,
          ApiEndpoints.keyCreateDirectory: draft.createDirectory,
        },
      );
      final json = asJsonMapOrEmpty(response.data);
      final projectJson = json[ApiEndpoints.keyProject];
      final project = projectJson is Map
          ? _projectFromJson(projectJson.cast<dynamic, dynamic>())
          : _projectFromJson(json);
      if (project == null) {
        return const Left(ParseFailure(message: 'Portfolio add returned no project.'));
      }
      return Right(project);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> removeProject(String id) async {
    try {
      await _dio.delete<dynamic>(ApiEndpoints.portfolioProjectById(id));
      return const Right(unit);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> launchProject(
    String id, {
    required String sessionId,
    required String mode,
    String? prompt,
  }) async {
    try {
      await _dio.post<dynamic>(
        ApiEndpoints.portfolioLaunch(id),
        data: {
          ApiEndpoints.keySessionId: sessionId,
          ApiEndpoints.keyMode: mode,
          ApiEndpoints.keyMessage: ?prompt,
        },
      );
      return const Right(unit);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  PortfolioProject? _projectFromJson(Map<dynamic, dynamic> json) {
    final id = json[ApiEndpoints.keyId];
    final name = json[ApiEndpoints.keyName];
    final category = json[ApiEndpoints.keyCategory];
    final path = json[ApiEndpoints.keyPath];
    if (id is! String || name is! String || category is! String || path is! String) {
      return null;
    }
    final stack = json[ApiEndpoints.keyStack];
    final description = json[ApiEndpoints.keyDescription];
    final lastOpenedRaw = json[ApiEndpoints.keyLastOpenedAt];
    return PortfolioProject(
      id: id,
      name: name,
      category: category,
      path: path,
      stack: stack is String ? stack : null,
      description: description is String ? description : null,
      lastOpenedAt: lastOpenedRaw is String
          ? DateTime.tryParse(lastOpenedRaw)
          : null,
    );
  }
}
