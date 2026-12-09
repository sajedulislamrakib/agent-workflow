import 'session_models.dart';

/// Abstraction for loading and persisting architecture sessions.
abstract interface class SessionRepository {
  List<SessionItem> loadInitialSessions();

  Future<void> saveSessions(List<SessionItem> sessions);
}
