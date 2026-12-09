import 'package:dio/dio.dart';

/// Factory creating configured [Dio] instances for the `data/` layer.
///
/// Never import or invoke this directly from `domain/` or `presentation/`.
abstract final class DioClientFactory {
  static Dio create({
    required String baseUrl,
    Duration connectTimeout = const Duration(seconds: 10),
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
        receiveTimeout: receiveTimeout,
        headers: {
          'Content-Type': 'application/json',
          ...?defaultHeaders,
        },
      ),
    );
  }
}
