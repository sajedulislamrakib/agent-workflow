import 'package:dio/dio.dart';

import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_failure_mapper.dart';
import '../../../core/network/json_parsing.dart';
import '../domain/upwork_job_models.dart';
import '../domain/upwork_repository.dart';

/// `Dio`-backed Upwork repository for `/api/integrations/upwork*`.
class UpworkApiRepository implements UpworkRepository {
  UpworkApiRepository({required this._dio});

  final Dio _dio;

  @override
  Future<Either<Failure, bool>> isConnected() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.integrations);
      final json = asJsonMapOrEmpty(response.data);
      final upwork = json[ApiEndpoints.keyUpwork];
      if (upwork is Map) {
        return Right(upwork[ApiEndpoints.keyConnected] == true);
      }
      return const Right(false);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> saveApiKey(String apiKey) async {
    try {
      await _dio.post<dynamic>(
        ApiEndpoints.upworkKey,
        data: {ApiEndpoints.keyApiKey: apiKey},
      );
      return const Right(unit);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, List<UpworkJob>>> searchJobs(String query) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.upworkJobs,
        queryParameters: {'q': query},
      );
      final json = asJsonMapOrEmpty(response.data);
      final raw = json[ApiEndpoints.keyJobs];
      if (raw is! List) return const Right([]);
      final jobs = raw
          .whereType<Map>()
          .map((m) => _jobFromJson(m.cast<String, dynamic>()))
          .whereType<UpworkJob>()
          .toList();
      return Right(jobs);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, List<UpworkJob>>> searchAlertJobs() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.upworkAlerts);
      final json = asJsonMapOrEmpty(response.data);
      final raw = json[ApiEndpoints.keyJobs];
      if (raw is! List) return const Right([]);
      final jobs = raw
          .whereType<Map>()
          .map((m) => _jobFromJson(m.cast<String, dynamic>()))
          .whereType<UpworkJob>()
          .toList();
      return Right(jobs);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, String>> coverLetterPrompt(UpworkJob job) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.upworkCoverLetter,
        data: {
          ApiEndpoints.keyJobTitle: job.title,
          ApiEndpoints.keyJobDescription: job.description,
        },
      );
      final json = asJsonMapOrEmpty(response.data);
      final prompt = json[ApiEndpoints.keyPrompt];
      if (prompt is! String || prompt.isEmpty) {
        return const Left(
          ParseFailure(message: 'Cover-letter endpoint returned no prompt.'),
        );
      }
      return Right(prompt);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  JobSource _sourceFromJson(Object? value) => switch (value) {
    'gmail-alert' => JobSource.gmailAlert,
    'capture' => JobSource.capture,
    _ => JobSource.api,
  };

  UpworkJob? _jobFromJson(Map<String, dynamic> json) {
    final id = json[ApiEndpoints.keyId];
    final title = json[ApiEndpoints.keyTitle];
    if (id is! String || title is! String) return null;
    final description = json[ApiEndpoints.keyDescription];
    final budget = json[ApiEndpoints.keyBudget];
    final posted = json[ApiEndpoints.keyPostedAt];
    final url = json[ApiEndpoints.keyUrl];
    final budgetMax = json[ApiEndpoints.keyBudgetMaxUsd];
    final budgetMin = json[ApiEndpoints.keyBudgetMinUsd];
    final verified = json[ApiEndpoints.keyClientPaymentVerified];
    final connects = json[ApiEndpoints.keyConnectsCost];
    return UpworkJob(
      id: id,
      title: title,
      description: description is String ? description : '',
      budget: budget is String ? budget : '—',
      postedAt: posted is String
          ? (DateTime.tryParse(posted) ?? DateTime.now())
          : DateTime.now(),
      url: url is String ? url : null,
      budgetMaxUsd: budgetMax is num ? budgetMax.toDouble() : null,
      budgetMinUsd: budgetMin is num ? budgetMin.toDouble() : null,
      clientPaymentVerified: verified == true,
      connectsCost: connects is num ? connects.toInt() : null,
      source: _sourceFromJson(json[ApiEndpoints.keySource]),
    );
  }
}
