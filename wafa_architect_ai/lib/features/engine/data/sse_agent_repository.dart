import 'dart:async';

import 'package:dio/dio.dart';

import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/cancel_token_binder.dart';
import '../../../core/network/dio_failure_mapper.dart';
import '../../chat/domain/chat_models.dart';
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

  CancelToken? _bindCancelToken(AgentCancellationToken? handle) =>
      bindCancelToken(handle, reason: 'Stopped by user');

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
    required String message,
    required String activeProjectPath,
    String? modelId,
    bool fastMode = false,
    List<String> mentions = const [],
    List<ChatAttachment> attachments = const [],
    AgentCancellationToken? cancelToken,
  }) async* {
    final dioToken = _bindCancelToken(cancelToken);

    try {
      final response = await _dio.post<ResponseBody>(
        ApiEndpoints.chatStream,
        data: {
          ApiEndpoints.keySessionId: sessionId,
          ApiEndpoints.keyActiveProjectPath: activeProjectPath,
          ApiEndpoints.keyMessage: message,
          ApiEndpoints.keyModelId: modelId,
          ApiEndpoints.keyFastMode: fastMode,
          ApiEndpoints.keyMentions: mentions,
          ApiEndpoints.keyAttachments: [
            for (final a in attachments) a.toJson(),
          ],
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

  Failure _mapDioException(DioException e) => mapDioExceptionToFailure(e);
}
