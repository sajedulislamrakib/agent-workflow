import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../chat/domain/chat_models.dart';
import '../../engine/domain/tool_activity.dart';
import '../domain/session_models.dart';
import '../domain/session_repository.dart';

const String _kSessionsStorageKey = 'wafa_architect_sessions_v1';

/// Persists real user sessions and conversation messages locally in [SharedPreferences].
/// Starts empty (no hardcoded dummy conversations).
class LocalSessionRepository implements SessionRepository {
  const LocalSessionRepository(this._prefs);

  final SharedPreferences? _prefs;

  @override
  List<SessionItem> loadInitialSessions() {
    final raw = _prefs?.getString(_kSessionsStorageKey);
    if (raw == null || raw.isEmpty) return const [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) return const [];
      return [
        for (final item in decoded)
          if (item is Map<String, dynamic>) _sessionFromJson(item),
      ];
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> saveSessions(List<SessionItem> sessions) async {
    final prefs = _prefs;
    if (prefs == null) return;
    final encoded = jsonEncode([
      for (final s in sessions) _sessionToJson(s),
    ]);
    await prefs.setString(_kSessionsStorageKey, encoded);
  }

  Map<String, dynamic> _sessionToJson(SessionItem s) => {
        'id': s.id,
        'title': s.title,
        'updatedAt': s.updatedAt.toIso8601String(),
        'displayTime': s.displayTime,
        'stack': s.stack,
        'workspaceId': s.workspaceId,
        'pinned': s.pinned,
        'messages': [for (final m in s.messages) _messageToJson(m)],
      };

  SessionItem _sessionFromJson(Map<String, dynamic> json) {
    final rawMsgs = json['messages'] as List<dynamic>? ?? const [];
    return SessionItem(
      id: (json['id'] as String?) ?? 'sess-restored',
      title: (json['title'] as String?) ?? 'Session',
      updatedAt:
          DateTime.tryParse((json['updatedAt'] as String?) ?? '') ??
              DateTime.now(),
      displayTime: (json['displayTime'] as String?) ?? '',
      stack: (json['stack'] as String?) ?? 'Flutter',
      workspaceId: (json['workspaceId'] as String?) ?? '',
      pinned: (json['pinned'] as bool?) ?? false,
      messages: [
        for (final m in rawMsgs)
          if (m is Map<String, dynamic>) _messageFromJson(m),
      ],
    );
  }

  Map<String, dynamic> _messageToJson(ChatMessage m) => {
        'id': m.id,
        'role': m.role.name,
        'content': m.content,
        'timestamp': m.timestamp,
        'activitySummary': m.activitySummary,
        'attachedContext': m.attachedContext,
        'activities': [
          for (final a in m.activities)
            {
              'id': a.id,
              'kind': a.kind.name,
              'label': a.label,
              'status': a.status == ToolStatus.running
                  ? ToolStatus.done.name
                  : a.status.name,
              'durationLabel': a.durationLabel,
              'filePath': a.filePath,
              'workspaceId': a.workspaceId,
              'errorDetails': a.errorDetails,
            },
        ],
      };

  ChatMessage _messageFromJson(Map<String, dynamic> json) {
    final roleName = (json['role'] as String?) ?? 'user';
    final rawActivities = json['activities'] as List<dynamic>? ?? const [];
    final rawContext = json['attachedContext'] as List<dynamic>? ?? const [];

    return ChatMessage(
      id: (json['id'] as String?) ?? 'msg',
      role: roleName == 'assistant' ? ChatRole.assistant : ChatRole.user,
      content: (json['content'] as String?) ?? '',
      timestamp: (json['timestamp'] as String?) ?? '',
      activitySummary: json['activitySummary'] as String?,
      attachedContext: rawContext.whereType<String>().toList(growable: false),
      activities: [
        for (final a in rawActivities)
          if (a is Map<String, dynamic>)
            ToolActivity(
              id: (a['id'] as String?) ?? 'tool',
              kind: ToolKind.values.firstWhere(
                (k) => k.name == a['kind'],
                orElse: () => ToolKind.read,
              ),
              label: (a['label'] as String?) ?? 'Tool',
              status: ToolStatus.values.firstWhere(
                (s) => s.name == a['status'],
                orElse: () => ToolStatus.done,
              ),
              durationLabel: a['durationLabel'] as String?,
              filePath: a['filePath'] as String?,
              workspaceId: a['workspaceId'] as String?,
              errorDetails: a['errorDetails'] as String?,
            ),
      ],
    );
  }
}
