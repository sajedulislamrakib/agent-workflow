import 'package:dio/dio.dart';

import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_failure_mapper.dart';
import '../../../core/network/json_parsing.dart';
import '../../chat/domain/chat_models.dart';
import '../../engine/domain/tool_activity.dart';
import '../domain/session_models.dart';
import '../domain/session_repository.dart';

/// `Dio`-backed [SessionRepository] against `GET /api/sessions`.
///
/// Local `SharedPreferences` only caches previously fetched threads for the
/// first frame; the backend is the source of truth.
class RemoteSessionRepository implements SessionRepository {
  RemoteSessionRepository({required this._dio});

  final Dio _dio;

  @override
  List<SessionItem> loadInitialSessions() => const [];

  @override
  Future<void> saveSessions(List<SessionItem> sessions) async {}

  @override
  Future<Either<Failure, List<SessionItem>>> fetchSessions() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.sessions);
      final body = asJsonMap(response.data);
      if (response.statusCode != 200 || body == null) {
        return Left(
          ServerFailure(
            message: 'Sessions returned HTTP ${response.statusCode}',
            statusCode: response.statusCode,
          ),
        );
      }
      final raw = body[ApiEndpoints.keySessions] ?? body['items'];
      final items = <SessionItem>[];
      if (raw is List) {
        for (final item in raw) {
          final map = asJsonMap(item);
          if (map != null) items.add(_sessionFromSummary(map));
        }
      }
      return Right(items);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'SESSIONS_FETCH'));
    }
  }

  @override
  Future<Either<Failure, SessionItem>> fetchSession(String sessionId) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.sessionById(sessionId),
      );
      final body = asJsonMap(response.data);
      if (response.statusCode != 200 || body == null) {
        return Left(
          ServerFailure(
            message: 'Session returned HTTP ${response.statusCode}',
            statusCode: response.statusCode,
          ),
        );
      }
      final sessionMap = asJsonMap(body[ApiEndpoints.keySession]) ?? body;
      final base = _sessionFromSummary(sessionMap);
      final rawMessages =
          body[ApiEndpoints.keyMessages] ?? sessionMap['messages'];
      final messages = <ChatMessage>[];
      if (rawMessages is List) {
        for (final item in rawMessages) {
          final map = asJsonMap(item);
          if (map != null) messages.add(_messageFromJson(map));
        }
      }
      return Right(base.copyWith(messages: messages));
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'SESSION_FETCH'));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteSession(String sessionId) async {
    try {
      await _dio.delete<dynamic>(ApiEndpoints.sessionById(sessionId));
      return const Right(unit);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: 'SESSION_DELETE'));
    }
  }

  SessionItem _sessionFromSummary(Map<String, dynamic> json) {
    final id = asString(json[ApiEndpoints.keyId] ?? json['sessionId']);
    final updated =
        DateTime.tryParse(
          asString(json[ApiEndpoints.keyUpdatedAtSnake] ?? json['updatedAt']),
        ) ??
        DateTime.now();
    final projectPath = asString(
      json[ApiEndpoints.keyActiveProjectPathSnake] ??
          json[ApiEndpoints.keyActiveProjectPath] ??
          json['projectPath'],
    );
    final title = asString(
      json[ApiEndpoints.keyTitle],
      fallback: 'Untitled session',
    );
    return SessionItem(
      id: id,
      title: title.isEmpty ? 'Untitled session' : title,
      updatedAt: updated,
      displayTime: _displayTime(updated),
      stack: asString(json['stack'], fallback: 'Flutter'),
      workspaceId: projectPath,
      activeProjectPath: projectPath,
      pinned: asBool(json['pinned']),
    );
  }

  ChatMessage _messageFromJson(Map<String, dynamic> json) {
    final roleRaw = asString(
      json[ApiEndpoints.keyRole],
      fallback: 'user',
    ).toLowerCase();
    final created = asString(
      json[ApiEndpoints.keyCreatedAtSnake] ?? json['createdAt'],
    );
    final toolsRaw =
        json[ApiEndpoints.keyToolsUsed] ??
        json['toolsUsed'] ??
        json['activities'];
    final activities = <ToolActivity>[];
    if (toolsRaw is List) {
      var idx = 0;
      for (final item in toolsRaw) {
        idx++;
        if (item is String && item.isNotEmpty) {
          activities.add(
            ToolActivity(
              id: 'tool-$idx',
              kind: _kindForTool(item),
              label: item,
              status: ToolStatus.done,
            ),
          );
        } else {
          final map = asJsonMap(item);
          if (map == null) continue;
          final name = asString(
            map[ApiEndpoints.keyName] ?? map['tool'] ?? map['label'],
            fallback: 'Tool',
          );
          activities.add(
            ToolActivity(
              id: asString(map[ApiEndpoints.keyId], fallback: 'tool-$idx'),
              kind: _kindForTool(name),
              label: name,
              status: ToolStatus.done,
              durationLabel: asString(map['durationLabel']).isEmpty
                  ? null
                  : asString(map['durationLabel']),
              filePath: asString(map['filePath']).isEmpty
                  ? null
                  : asString(map['filePath']),
              errorDetails:
                  asString(map['errorDetails'] ?? map['error']).isEmpty
                  ? null
                  : asString(map['errorDetails'] ?? map['error']),
            ),
          );
        }
      }
    }
    return ChatMessage(
      id: asString(
        json[ApiEndpoints.keyId],
        fallback: 'msg-${created.hashCode}',
      ),
      role: roleRaw == 'assistant' ? ChatRole.assistant : ChatRole.user,
      content: asString(json[ApiEndpoints.keyContent] ?? json['text']),
      timestamp: created.isEmpty ? '' : created,
      activities: activities,
      activitySummary: activities.isEmpty
          ? null
          : 'Used ${activities.length} tool${activities.length == 1 ? '' : 's'}',
    );
  }

  ToolKind _kindForTool(String name) {
    final n = name.toLowerCase();
    if (n.contains('tavily') || n.contains('web') || n.contains('search')) {
      return ToolKind.web;
    }
    if (n.contains('rag') ||
        n.contains('style') ||
        n.contains('memory') ||
        n.contains('brain')) {
      return ToolKind.rag;
    }
    if (n.contains('write') ||
        n.contains('scaffold') ||
        n.contains('replace') ||
        n.contains('patch')) {
      return ToolKind.write;
    }
    if (n.contains('terminal') ||
        n.contains('command') ||
        n.contains('shell') ||
        n.contains('run_')) {
      return ToolKind.shell;
    }
    return ToolKind.read;
  }

  String _displayTime(DateTime at) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(at.year, at.month, at.day);
    if (day == today) return 'Today';
    if (day == today.subtract(const Duration(days: 1))) return 'Yesterday';
    final diff = today.difference(day).inDays;
    if (diff <= 7) return '${diff}d ago';
    return '${at.year}-${at.month.toString().padLeft(2, '0')}-${at.day.toString().padLeft(2, '0')}';
  }
}
