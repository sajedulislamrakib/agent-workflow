import 'package:flutter/foundation.dart';

import '../../chat/domain/chat_models.dart';

enum DateBucket {
  today('Today'),
  yesterday('Yesterday'),
  previous7Days('Previous 7 Days'),
  earlier('Earlier');

  const DateBucket(this.label);
  final String label;
}

@immutable
class SessionItem {
  const SessionItem({
    required this.id,
    required this.title,
    required this.updatedAt,
    required this.displayTime,
    required this.stack,
    required this.workspaceId,
    this.activeProjectPath = '',
    this.pinned = false,
    this.messages = const [],
  });

  final String id;
  final String title;
  final DateTime updatedAt;
  final String displayTime;
  final String stack;
  final String workspaceId;

  /// Backend `session.active_project_path` (absolute POSIX path, may be
  /// empty for local-only threads). Distinct from [workspaceId], which is
  /// a local workspace identifier for locally created sessions.
  final String activeProjectPath;
  final bool pinned;
  final List<ChatMessage> messages;

  /// Project path to restore when this thread becomes active.
  String get projectPath =>
      activeProjectPath.isNotEmpty ? activeProjectPath : workspaceId;

  SessionItem copyWith({
    String? id,
    String? title,
    DateTime? updatedAt,
    String? displayTime,
    String? stack,
    String? workspaceId,
    String? activeProjectPath,
    bool? pinned,
    List<ChatMessage>? messages,
  }) {
    return SessionItem(
      id: id ?? this.id,
      title: title ?? this.title,
      updatedAt: updatedAt ?? this.updatedAt,
      displayTime: displayTime ?? this.displayTime,
      stack: stack ?? this.stack,
      workspaceId: workspaceId ?? this.workspaceId,
      activeProjectPath: activeProjectPath ?? this.activeProjectPath,
      pinned: pinned ?? this.pinned,
      messages: messages ?? this.messages,
    );
  }
}

@immutable
class SessionGroup {
  const SessionGroup({required this.bucket, required this.sessions});

  final DateBucket bucket;
  final List<SessionItem> sessions;
}
