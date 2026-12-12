import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import 'google_workspace_models.dart';

/// Google Workspace connection + digest contract (`/api/integrations/google*`).
abstract class WorkspaceAuthRepository {
  /// Whether a Google connection exists on the backend.
  Future<Either<Failure, bool>> isConnected();

  /// Saves app-entered OAuth credentials on the backend (stored 0600;
  /// the secret is never echoed back).
  Future<Either<Failure, Unit>> saveConfig({
    required String clientId,
    required String clientSecret,
  });

  /// Whether OAuth credentials are stored (app or env fallback).
  Future<Either<Failure, bool>> isConfigured();

  /// Starts the OAuth2 PKCE flow. Returns the browser auth URL; the caller
  /// opens it and captures the loopback callback, then calls [completeAuth].
  Future<Either<Failure, ({String authUrl, String state})>> startAuth({
    required String redirectUri,
    bool includeWriteScopes = false,
  });

  /// Exchanges the captured authorization code for stored tokens.
  Future<Either<Failure, Unit>> completeAuth({
    required String code,
    required String redirectUri,
    String? verifier,
  });

  /// Fetches the daily digest (401 → [ProductivityDisconnected] by caller).
  Future<Either<Failure, DailyDigest>> fetchDigest();

  /// Fetches rule-triaged unread mail (important vs other, with reasons).
  Future<Either<Failure, InboxTriage>> fetchTriage();

  /// Returns the reply-draft prompt scaffold for one important message.
  /// Drafting happens in chat; sending is a separate confirm-gated step.
  Future<Either<Failure, String>> draftReplyPrompt(TriagedMail mail);

  /// Sends an approved reply. The backend refuses without
  /// `confirmed: true` — this method is only called from the approval UI.
  Future<Either<Failure, Unit>> sendMail({
    required String to,
    required String subject,
    required String body,
  });

  /// Calendar create is NOT confirm-gated (plan Decision 3): only mail
  /// send is. This fires immediately on invocation.
  Future<Either<Failure, Unit>> createCalendarEvent({
    required String summary,
    required String startIso,
    required String endIso,
    String? description,
  });

  /// Whether stored tokens carry the full-CRUD grant (Phase 0).
  Future<Either<Failure, bool>> hasFullAccess();

  // ── Gmail CRUD ──
  Future<Either<Failure, ({List<MailSummary> messages, String? nextPageToken})>>
  listMail({String? q, String? label, int maxResults = 25, String? pageToken});

  Future<Either<Failure, MailDetail>> getMail(String id);

  Future<Either<Failure, Unit>> modifyMail(
    String id, {
    List<String> addLabelIds = const [],
    List<String> removeLabelIds = const [],
  });

  Future<Either<Failure, Unit>> trashMail(String id);

  // ── Calendar CRUD ──
  Future<Either<Failure, List<WorkspaceCalendarEvent>>> listEvents({
    String? timeMin,
    String? timeMax,
    String? q,
  });

  Future<Either<Failure, Unit>> updateCalendarEvent(
    String id, {
    String? summary,
    String? startIso,
    String? endIso,
    String? description,
  });

  Future<Either<Failure, Unit>> deleteCalendarEvent(String id);

  // ── Drive CRUD ──
  Future<Either<Failure, ({List<DriveFileItem> files, String? nextPageToken})>>
  listDriveFiles({String? q, String? pageToken});

  Future<Either<Failure, DriveFileItem?>> createDriveFolder({
    required String name,
    String? parentId,
  });

  Future<Either<Failure, DriveFileItem?>> renameDriveFile(
    String id,
    String name,
  );

  Future<Either<Failure, Unit>> trashDriveFile(String id);

  Future<Either<Failure, DriveFileItem?>> uploadDriveFile({
    required String name,
    required String contentBase64,
    String? mimeType,
    String? parentId,
  });

  // ── Triage rules ──
  Future<Either<Failure, TriageRules>> fetchTriageRules();
  Future<Either<Failure, Unit>> saveTriageRules(TriageRules rules);

  /// Clears stored tokens on the backend.
  Future<Either<Failure, Unit>> disconnect();
}
