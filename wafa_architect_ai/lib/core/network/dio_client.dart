import 'package:dio/dio.dart';

import '../../features/auth/application/auth_controller.dart';

/// Factory creating configured [Dio] instances for the `data/` layer.
///
/// Never import or invoke this directly from `domain/` or `presentation/`.
///
/// Every instance gets the [AuthHeaderInterceptor] so Supabase bearer
/// tokens are attached automatically when signed in; with no session
/// (local open mode) requests are sent unchanged.
abstract final class DioClientFactory {
  static Dio create({
    required String baseUrl,
    Duration connectTimeout = const Duration(seconds: 15),
    Duration sendTimeout = const Duration(seconds: 30),
    Duration receiveTimeout = const Duration(minutes: 5),
    Map<String, Object?>? defaultHeaders,
  }) {
    final normalizedBase =
        baseUrl.startsWith('http://') || baseUrl.startsWith('https://')
        ? baseUrl
        : 'http://$baseUrl';

    return Dio(
      BaseOptions(
        baseUrl: normalizedBase,
        connectTimeout: connectTimeout,
        sendTimeout: sendTimeout,
        receiveTimeout: receiveTimeout,
        headers: {'Content-Type': 'application/json', ...?defaultHeaders},
      ),
    )..interceptors.add(AuthHeaderInterceptor());
  }
}
