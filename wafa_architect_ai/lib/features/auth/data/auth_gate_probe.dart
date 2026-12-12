import 'package:dio/dio.dart';

import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';

/// Probes backend `GET /api/health?detail=full` for the auth gate flag.
///
/// Returns `dependencies.authGateEnabled` (backend `REQUIRE_AUTH` switch),
/// or `null` when unknown (backend offline / old backend). Callers treat
/// `null` as gate OFF so local development never blocks on a dead probe.
Future<bool?> probeAuthGateEnabled() async {
  try {
    final dio = DioClientFactory.create(
      baseUrl: ApiEndpoints.defaultBaseUrl,
      connectTimeout: const Duration(seconds: 3),
      sendTimeout: const Duration(seconds: 3),
      receiveTimeout: const Duration(seconds: 5),
    );
    final res = await dio.get<dynamic>(
      '${ApiEndpoints.health}?detail=full',
    );
    final body = res.data;
    if (body is Map) {
      final deps = body['dependencies'];
      if (deps is Map) {
        final enabled = deps['authGateEnabled'];
        if (enabled is bool) return enabled;
      }
    }
    return null;
  } on DioException {
    return null;
  } catch (_) {
    return null;
  }
}
