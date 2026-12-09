import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../chat/domain/chat_models.dart';
import '../../shell/application/layout_controller.dart';
import '../data/local_session_repository.dart';
import '../domain/session_models.dart';
import '../domain/session_repository.dart';

final sessionRepositoryProvider = Provider<SessionRepository>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return LocalSessionRepository(prefs);
});

@immutable
class SessionsState {
  const SessionsState({
    required this.sessions,
    required this.activeSessionId,
    this.searchQuery = '',
  });

  final List<SessionItem> sessions;
  final String? activeSessionId;
  final String searchQuery;

  SessionItem? get activeSession {
    if (sessions.isEmpty) return null;
    if (activeSessionId == null) return sessions.first;
    for (final s in sessions) {
      if (s.id == activeSessionId) return s;
    }
    return sessions.first;
  }

  SessionsState copyWith({
    List<SessionItem>? sessions,
    String? activeSessionId,
    bool clearActiveId = false,
    String? searchQuery,
  }) {
    return SessionsState(
      sessions: sessions ?? this.sessions,
      activeSessionId:
          clearActiveId ? null : (activeSessionId ?? this.activeSessionId),
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}

final sessionsControllerProvider =
    NotifierProvider<SessionsController, SessionsState>(SessionsController.new);

class SessionsController extends Notifier<SessionsState> {
  @override
  SessionsState build() {
    final repo = ref.watch(sessionRepositoryProvider);
    final initial = repo.loadInitialSessions();
    return SessionsState(
      sessions: initial,
      activeSessionId: initial.isNotEmpty ? initial.first.id : null,
    );
  }

  void _persist(List<SessionItem> nextSessions) {
    unawaited(ref.read(sessionRepositoryProvider).saveSessions(nextSessions));
  }

  void selectSession(String id) {
    state = state.copyWith(activeSessionId: id);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  String createNewSession({
    String workspaceId = '',
    String? title,
  }) {
    final id = 'macos-session-${DateTime.now().millisecondsSinceEpoch}';
    final session = SessionItem(
      id: id,
      title: title ?? 'Untitled Architecture Session',
      updatedAt: DateTime.now(),
      displayTime: 'Just now',
      stack: 'Flutter',
      workspaceId: workspaceId,
      messages: const [],
    );
    final next = [session, ...state.sessions];
    state = state.copyWith(sessions: next, activeSessionId: id);
    _persist(next);
    return id;
  }

  void renameSession(String id, String nextTitle) {
    final cleaned = nextTitle.trim();
    if (cleaned.isEmpty) return;
    final next = [
      for (final s in state.sessions)
        if (s.id == id) s.copyWith(title: cleaned) else s,
    ];
    state = state.copyWith(sessions: next);
    _persist(next);
  }

  void togglePin(String id) {
    final next = [
      for (final s in state.sessions)
        if (s.id == id) s.copyWith(pinned: !s.pinned) else s,
    ];
    state = state.copyWith(sessions: next);
    _persist(next);
  }

  void deleteSession(String id) {
    final next =
        state.sessions.where((s) => s.id != id).toList(growable: false);
    final nextActive = state.activeSessionId == id
        ? (next.isNotEmpty ? next.first.id : null)
        : state.activeSessionId;
    state = state.copyWith(
      sessions: next,
      activeSessionId: nextActive,
      clearActiveId: nextActive == null,
    );
    _persist(next);
  }

  void appendMessages(
    String sessionId,
    List<ChatMessage> newMessages, {
    String? deriveTitleFromPrompt,
  }) {
    final next = [
      for (final s in state.sessions)
        if (s.id == sessionId)
          s.copyWith(
            title: (deriveTitleFromPrompt != null &&
                    s.title == 'Untitled Architecture Session')
                ? deriveTitleFromPrompt
                : s.title,
            updatedAt: DateTime.now(),
            displayTime: 'Just now',
            messages: [...s.messages, ...newMessages],
          )
        else
          s,
    ];
    state = state.copyWith(sessions: next);
    _persist(next);
  }

  void updateMessage(
    String sessionId,
    String messageId,
    ChatMessage Function(ChatMessage current) updater,
  ) {
    final next = [
      for (final s in state.sessions)
        if (s.id == sessionId)
          s.copyWith(
            messages: [
              for (final m in s.messages)
                if (m.id == messageId) updater(m) else m,
            ],
          )
        else
          s,
    ];
    state = state.copyWith(sessions: next);
    _persist(next);
  }

  void updateBlueprint(
    String blueprintId,
    BlueprintData Function(BlueprintData current) updater,
  ) {
    final next = [
      for (final s in state.sessions)
        s.copyWith(
          messages: [
            for (final m in s.messages)
              if (m.blueprint?.id == blueprintId)
                m.copyWith(blueprint: updater(m.blueprint!))
              else
                m,
          ],
        ),
    ];
    state = state.copyWith(sessions: next);
    _persist(next);
  }

  void replaceBlueprintInFirstSession(BlueprintData blueprint) {
    if (state.sessions.isEmpty) return;
    final first = state.sessions.first;
    final next = [
      for (final s in state.sessions)
        if (s.id == first.id)
          s.copyWith(
            messages: [
              for (final m in s.messages)
                if (m.blueprint != null) m.copyWith(blueprint: blueprint) else m,
            ],
          )
        else
          s,
    ];
    state = state.copyWith(activeSessionId: first.id, sessions: next);
    _persist(next);
  }
}
