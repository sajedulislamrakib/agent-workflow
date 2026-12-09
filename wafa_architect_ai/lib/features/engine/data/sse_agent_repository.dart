import 'dart:async';

import 'package:dio/dio.dart';

import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import '../../../core/network/api_endpoints.dart';
import '../domain/agent_event.dart';
import '../domain/agent_repository.dart';
import 'sse_event_parser.dart';

/// Real `Dio`-backed Server-Sent Events implementation of [AgentRepository]
/// matching the Wafa Architect AI backend specification (`http://localhost:3333`).
class SseAgentRepository implements AgentRepository {
  SseAgentRepository({
    required this._dio,
    this._parser = const SseEventParser(),
  });

  final Dio _dio;
  final SseEventParser _parser;

  CancelToken? _bindCancelToken(AgentCancellationToken? handle) {
    if (handle == null) return null;
    final token = CancelToken();
    handle.addListener(() {
      if (!token.isCancelled) {
        token.cancel('Stopped by user');
      }
    });
    return token;
  }

  @override
  Future<Either<Failure, EngineStatusInfo>> checkHealth() async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.health,
        options: Options(
          sendTimeout: ApiEndpoints.healthTimeout,
          receiveTimeout: ApiEndpoints.healthTimeout,
        ),
      );
      if (response.statusCode == 200) {
        final body = response.data;
        if (body is Map<String, dynamic>) {
          final status = body[ApiEndpoints.keyStatus] as String?;
          final engine = body[ApiEndpoints.keyEngine] as String?;
          return Right(
            EngineStatusInfo(
              isOnline: status == null ||
                  status == ApiEndpoints.healthStatusOnline,
              engineName: engine,
            ),
          );
        }
        return const Right(EngineStatusInfo(isOnline: true));
      }
      return Left(
        ServerFailure(
          message: 'Health check returned HTTP ${response.statusCode}',
          statusCode: response.statusCode,
        ),
      );
    } on DioException catch (e) {
      return Left(_mapDioException(e));
    } catch (e) {
      return Left(NetworkFailure(message: e.toString()));
    }
  }

  @override
  Stream<AgentEvent> sendPrompt({
    required String sessionId,
    required String prompt,
    required List<String> attachedContext,
    required String workspaceId,
    required String model,
    required String stack,
    AgentCancellationToken? cancelToken,
  }) async* {
    final dioToken = _bindCancelToken(cancelToken);
    final composedMessage = attachedContext.isEmpty
        ? prompt
        : 'Context: ${attachedContext.join(', ')}\n\n$prompt';

    try {
      final response = await _dio.post<ResponseBody>(
        ApiEndpoints.chatStream,
        data: {
          ApiEndpoints.keySessionId: sessionId,
          ApiEndpoints.keyMessage: composedMessage,
        },
        cancelToken: dioToken,
        options: Options(
          responseType: ResponseType.stream,
          headers: const {'Accept': 'text/event-stream'},
        ),
      );

      final body = response.data;
      if (body == null) {
        yield AgentErrorEvent(
          code: 'EMPTY_STREAM',
          message: 'Local engine returned an empty SSE stream.',
          recoverable: true,
          timestamp: DateTime.now(),
        );
        return;
      }

      yield* _parser.parseByteStream(body.stream);
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) return;
      final failure = _mapDioException(e);
      yield AgentErrorEvent(
        code: failure.code ?? 'DIO_ERROR',
        message: failure.message,
        recoverable: true,
        timestamp: DateTime.now(),
      );
    } catch (e) {
      yield AgentErrorEvent(
        code: 'STREAM_ERROR',
        message: e.toString(),
        recoverable: true,
        timestamp: DateTime.now(),
      );
    }
  }

  @override
  Future<Either<Failure, Unit>> resetSession({
    required String sessionId,
    AgentCancellationToken? cancelToken,
  }) async {
    try {
      await _dio.post<dynamic>(
        ApiEndpoints.resetSession,
        data: {ApiEndpoints.keySessionId: sessionId},
        cancelToken: _bindCancelToken(cancelToken),
      );
      return const Right(unit);
    } on DioException catch (e) {
      return Left(_mapDioException(e));
    } catch (e) {
      return Left(NetworkFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> approveBlueprint({
    required String sessionId,
    required String blueprintId,
    AgentCancellationToken? cancelToken,
  }) async {
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> requestBlueprintRevision({
    required String sessionId,
    required String blueprintId,
    required String feedback,
    AgentCancellationToken? cancelToken,
  }) async {
    return const Right(unit);
  }

  Failure _mapDioException(DioException e) {
    return switch (e.type) {
      DioExceptionType.cancel => const CancelledFailure(),
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.transformTimeout =>
        TimeoutFailure(
          message: e.message ?? 'Request timed out',
          code: 'TIMEOUT',
        ),
      DioExceptionType.badResponse => ServerFailure(
          message: 'Engine returned HTTP ${e.response?.statusCode ?? 500}',
          statusCode: e.response?.statusCode,
          code: 'HTTP_${e.response?.statusCode ?? 500}',
        ),
      DioExceptionType.connectionError ||
      DioExceptionType.badCertificate ||
      DioExceptionType.unknown =>
        NetworkFailure(
          message: e.message ?? 'Local engine unreachable',
          code: 'CONNECTION_ERROR',
        ),
    };
  }
}
