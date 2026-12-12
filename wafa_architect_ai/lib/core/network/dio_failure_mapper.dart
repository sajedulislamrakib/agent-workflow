import 'package:dio/dio.dart';

import '../error/failures.dart';

/// Maps a [DioException] into the typed [Failure] hierarchy used by `domain/`.
///
/// Lives in `core/network/` so every `data/` repository can translate transport
/// errors identically without importing Dio into `domain/` or `presentation/`.
Failure mapDioExceptionToFailure(DioException e) {
  return switch (e.type) {
    DioExceptionType.cancel => const CancelledFailure(),
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.transformTimeout => TimeoutFailure(
      message: e.message ?? 'Request timed out',
      code: 'TIMEOUT',
    ),
    DioExceptionType.badResponse => ServerFailure(
      message:
          _serverErrorMessage(e) ??
          'Engine returned HTTP ${e.response?.statusCode ?? 500}',
      statusCode: e.response?.statusCode,
      code: 'HTTP_${e.response?.statusCode ?? 500}',
    ),
    DioExceptionType.connectionError ||
    DioExceptionType.badCertificate ||
    DioExceptionType.unknown => NetworkFailure(
      message: e.message ?? 'Local engine unreachable',
      code: 'CONNECTION_ERROR',
    ),
  };
}

/// Extracts the backend's `{ "error": "..." }` message (see the engine's
/// centralized error middleware) so failures like provider-discovery 502s
/// explain themselves instead of collapsing to a bare HTTP code.
String? _serverErrorMessage(DioException e) {
  final data = e.response?.data;
  if (data is Map) {
    final error = data['error']?.toString().trim();
    if (error != null && error.isNotEmpty) {
      return error.length > 300 ? error.substring(0, 300) : error;
    }
  }
  return null;
}
