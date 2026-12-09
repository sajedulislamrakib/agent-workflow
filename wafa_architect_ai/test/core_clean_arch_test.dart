import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafa_architect_ai/core/error/either.dart';
import 'package:wafa_architect_ai/core/error/failures.dart';
import 'package:wafa_architect_ai/core/network/dio_client.dart';

void main() {
  test('Either folds and maps Left/Right cleanly', () {
    const Either<Failure, int> ok = Right(42);
    const Either<Failure, int> err = Left(NetworkFailure(message: 'Offline'));

    expect(ok.isRight, isTrue);
    expect(ok.map((v) => v + 1).fold((_) => -1, (v) => v), 43);
    expect(
      err.fold((f) => f.message, (_) => 'ok'),
      'Offline',
    );
  });

  test('DioClientFactory normalizes baseUrl and configures timeouts', () {
    final Dio dio = DioClientFactory.create(baseUrl: 'localhost:3333');
    expect(dio.options.baseUrl, 'http://localhost:3333');
    expect(dio.options.connectTimeout, const Duration(seconds: 10));
    expect(dio.options.headers['Content-Type'], 'application/json');
  });
}
