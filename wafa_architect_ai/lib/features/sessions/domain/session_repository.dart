import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import 'session_models.dart';

/// Abstraction for loading and persisting architecture sessions.
abstract interface class SessionRepository {
  /// Synchronous local cache used for the first frame (empty when the engine
  /// has not responded yet; never seeded with demo data).
  List<SessionItem> loadInitialSessions();

  /// Persists the current session list to the local cache.
  Future<void> saveSessions(List<SessionItem> sessions);

  /// `GET /api/sessions` — persisted threads from the backend.
  Future<Either<Failure, List<SessionItem>>> fetchSessions();

  /// `GET /api/sessions/:id` — full thread incl. messages and `tools_used`.
  Future<Either<Failure, SessionItem>> fetchSession(String sessionId);

  /// `DELETE /api/sessions/:id`.
  Future<Either<Failure, Unit>> deleteSession(String sessionId);
}
