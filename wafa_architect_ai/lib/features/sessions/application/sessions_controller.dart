import 'dart:async';

import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/widgets/wafa_toast.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../chat/domain/chat_models.dart';
import '../../shell/application/layout_controller.dart';
import '../data/remote_session_repository.dart';
import '../domain/session_models.dart';
import '../domain/session_repository.dart';

final sessionRepositoryProvider = Provider<SessionRepository>((ref) {
  final endpoint = ref.watch(modelContextProvider.select((c) => c.endpoint));
  final dio = DioClientFactory.create(
    baseUrl: endpoint,
    connectTimeout: ApiEndpoints.connectTimeout,
    receiveTimeout: ApiEndpoints.receiveTimeout,
  );
  ref.onDispose(dio.close);
  return RemoteSessionRepository(dio: dio);
});

@immutable
class SessionsState {
  const SessionsState({
    required this.sessions,
    required this.activeSessionId,
    this.searchQuery = '',
    this.loadingSessionId,
    this.sessionLoadError,
  });

  final List<SessionItem> sessions;
  final String? activeSessionId;
  final String searchQuery;

  /// Id of the thread currently hydrating via `GET /api/sessions/:id`.
  /// The chat canvas must show its loading state (and no stale messages)
  /// while this is non-null.
  final String? loadingSessionId;

  /// Last hydration failure message, surfaced instead of silently keeping
  /// the previous thread on screen.
  final String? sessionLoadError;

  bool get isLoadingSession => loadingSessionId != null;

  SessionItem? get activeSession {
    if (sessions.isEmpty || activeSessionId == null) return null;
    for (final s in sessions) {
      if (s.id == activeSessionId) return s;
    }
    return null;
  }

  SessionsState copyWith({
    List<SessionItem>? sessions,
    String? activeSessionId,
    bool clearActiveId = false,
    String? searchQuery,
    String? loadingSessionId,
    bool clearLoadingSession = false,
    String? sessionLoadError,
    bool clearSessionLoadError = false,
  }) {
    return SessionsState(
      sessions: sessions ?? this.sessions,
      activeSessionId: clearActiveId
          ? null
          : (activeSessionId ?? this.activeSessionId),
      searchQuery: searchQuery ?? this.searchQuery,
      loadingSessionId: clearLoadingSession
          ? null
          : (loadingSessionId ?? this.loadingSessionId),
      sessionLoadError: clearSessionLoadError
          ? null
          : (sessionLoadError ?? this.sessionLoadError),
    );
  }
}

final sessionsControllerProvider =
    NotifierProvider<SessionsController, SessionsState>(SessionsController.new);

class SessionsController extends Notifier<SessionsState> {
  bool _disposed = false;

  /// Monotonic hydration token: a slow `GET /api/sessions/:id` response for
  /// a previously clicked thread must never overwrite the thread the user
  /// most recently selected.
  int _hydrateSeq = 0;

  @override
  SessionsState build() {
    ref.onDispose(() => _disposed = true);
    final repo = ref.watch(sessionRepositoryProvider);
    final initial = repo.loadInitialSessions();
    // Backend is the source of truth — hydrate persisted threads live.
    unawaited(Future<void>.microtask(refreshFromBackend));
    return SessionsState(
      sessions: initial,
      activeSessionId: initial.isNotEmpty ? initial.first.id : null,
    );
  }

  /// `GET /api/sessions` — replaces local state with persisted backend threads.
  Future<void> refreshFromBackend() async {
    final result = await ref.read(sessionRepositoryProvider).fetchSessions();
    if (_disposed) return;
    result.fold((_) {}, (fetched) {
      final merged = _mergeFetched(fetched);
      state = state.copyWith(
        sessions: merged,
        activeSessionId:
            state.activeSessionId ??
            (merged.isNotEmpty ? merged.first.id : null),
        clearActiveId: merged.isEmpty,
      );
    });
  }

  /// Hydrates a single thread (`GET /api/sessions/:id`): replaces the
  /// summary with the full message history (incl. `tools_used` badges) and
  /// carries `session.active_project_path` for workspace sync.
  Future<void> hydrateSession(String sessionId) async {
    final seq = ++_hydrateSeq;
    final result = await ref
        .read(sessionRepositoryProvider)
        .fetchSession(sessionId);
    if (_disposed || seq != _hydrateSeq) return;
    result.fold(
      (failure) {
        if (state.activeSessionId != sessionId) return;
        state = state.copyWith(
          clearLoadingSession: true,
          sessionLoadError: failure.message,
        );
        ref
            .read(toastControllerProvider.notifier)
            .push(
              'Failed to load session: ${failure.message}',
              WafaToastTone.error,
            );
      },
      (hydrated) {
        final next = [
          for (final s in state.sessions)
            if (s.id == hydrated.id) hydrated else s,
        ];
        if (!next.any((s) => s.id == hydrated.id)) next.insert(0, hydrated);
        state = state.copyWith(
          sessions: next,
          activeSessionId: hydrated.id,
          clearLoadingSession: true,
          clearSessionLoadError: true,
        );
      },
    );
  }

  List<SessionItem> _mergeFetched(List<SessionItem> fetched) {
    final byId = {for (final s in state.sessions) s.id: s};
    final fetchedIds = fetched.map((f) => f.id).toSet();
    return [
      // Backend threads are canonical; keep local messages when the summary
      // carries none (hydration happens on select).
      for (final f in fetched)
        f.messages.isEmpty && (byId[f.id]?.messages.isNotEmpty ?? false)
            ? byId[f.id]!.copyWith(
                title: f.title,
                updatedAt: f.updatedAt,
                displayTime: f.displayTime,
                stack: f.stack,
                workspaceId: f.workspaceId,
                activeProjectPath: f.activeProjectPath,
              )
            : f,
      // Local-only threads (just created, not yet persisted) survive refresh.
      for (final s in state.sessions)
        if (!fetchedIds.contains(s.id)) s,
    ];
  }

  void _persist(List<SessionItem> nextSessions) {
    unawaited(ref.read(sessionRepositoryProvider).saveSessions(nextSessions));
  }

  /// Sidebar thread click: activates [id] immediately (the canvas clears
  /// the previous thread and shows loading) and hydrates it from
  /// `GET /api/sessions/:id`.
  void selectSession(String id) {
    state = state.copyWith(
      activeSessionId: id,
      loadingSessionId: id,
      clearSessionLoadError: true,
    );
    unawaited(hydrateSession(id));
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  String createNewSession({String workspaceId = '', String? title}) {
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
    unawaited(ref.read(sessionRepositoryProvider).deleteSession(id));
    final next = state.sessions
        .where((s) => s.id != id)
        .toList(growable: false);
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
            title:
                (deriveTitleFromPrompt != null &&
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

  /// Applies [updater] to every blueprint linked to agile backlog item
  /// [backlogItemId] across all sessions (backend-driven progress sync).
  void updateBlueprintsByBacklogItem(
    String backlogItemId,
    BlueprintData Function(BlueprintData current) updater,
  ) {
    if (backlogItemId.isEmpty) return;
    final next = [
      for (final s in state.sessions)
        s.copyWith(
          messages: [
            for (final m in s.messages)
              if (m.blueprint?.backlogItemId == backlogItemId)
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
                if (m.blueprint != null)
                  m.copyWith(blueprint: blueprint)
                else
                  m,
            ],
          )
        else
          s,
    ];
    state = state.copyWith(activeSessionId: first.id, sessions: next);
    _persist(next);
  }
}
