import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../shell/application/layout_controller.dart';
import '../../chat/application/chat_controller.dart';
import '../data/google_oauth_service.dart';
import '../data/google_workspace_repository.dart';
import '../domain/google_workspace_models.dart';
import '../domain/workspace_auth_repository.dart';

/// Dio-backed Google Workspace repository provider (single client source).
final googleWorkspaceRepositoryProvider = Provider<WorkspaceAuthRepository>((
  ref,
) {
  final endpoint = ref.watch(modelContextProvider.select((c) => c.endpoint));
  final dio = DioClientFactory.create(
    baseUrl: endpoint,
    connectTimeout: ApiEndpoints.connectTimeout,
    receiveTimeout: ApiEndpoints.receiveTimeout,
  );
  ref.onDispose(dio.close);
  return GoogleWorkspaceRepository(dio: dio);
});

/// Browser loopback sign-in service (injectable in tests).
final googleOAuthServiceProvider = Provider<GoogleOAuthService>(
  (_) => GoogleOAuthService(),
);

/// Personal Productivity portal state: Google Workspace connection + daily
/// digest. One owner (AGENTS.md §10). All data comes from the live backend
/// `/api/integrations/*` surface — honestly disconnected until OAuth2
/// credentials are configured server-side (zero mock data).
class ProductivityController extends Notifier<ProductivityState> {
  @override
  ProductivityState build() {
    // Probe connection after first build (provider mutation during build
    // throws). Fire-and-forget; errors resolve to Disconnected.
    Future.microtask(_probeConnection);
    return const ProductivityDisconnected();
  }

  Future<void> _probeConnection() async {
    try {
      final result = await ref
          .read(googleWorkspaceRepositoryProvider)
          .isConnected();
      final connected = result.fold((_) => false, (value) => value);
      if (!connected) return;
      await refreshDigest();
    } catch (_) {
      // Engine offline → stay honestly disconnected.
    }
  }

  /// Saves app-entered OAuth credentials on the backend (0600 store —
  /// no `.env` editing), then runs the full sign-in.
  Future<void> saveCredentialsAndConnect({
    required String clientId,
    required String clientSecret,
  }) async {
    final id = clientId.trim();
    final secret = clientSecret.trim();
    if (id.isEmpty || secret.isEmpty) {
      state = const ProductivityError(
        message: 'Paste both the Client ID and Client Secret from Google Cloud Console.',
      );
      return;
    }
    state = const ProductivityConnecting();
    final saved = await ref
        .read(googleWorkspaceRepositoryProvider)
        .saveConfig(clientId: id, clientSecret: secret);
    final savedOk = saved.fold((_) => false, (_) => true);
    if (!savedOk) {
      state = ProductivityError(
        message: saved.fold((f) => f.message, (_) => ''),
      );
      return;
    }
    await connectGoogleWorkspace();
  }

  /// Runs the Google OAuth2 PKCE loopback sign-in: backend issues the
  /// auth URL, the browser opens, Google redirects to a one-shot local
  /// server, and the code is exchanged through the backend. Any failure
  /// surfaces honestly — the portal never claims a connection it lacks.
  Future<void> connectGoogleWorkspace({bool includeWriteScopes = false}) async {
    state = const ProductivityConnecting();
    final repo = ref.read(googleWorkspaceRepositoryProvider);
    final oauth = ref.read(googleOAuthServiceProvider);

    try {
      final redirectUri = await oauth.allocateRedirectUri();
      final started = await repo.startAuth(
        redirectUri: redirectUri,
        includeWriteScopes: includeWriteScopes,
      );
      final start = started.fold<({String authUrl, String state})?>(
        (_) => null,
        (value) => value,
      );
      if (start == null) {
        state = ProductivityError(
          message: started.fold((f) => f.message, (_) => ''),
        );
        return;
      }

      final code = await oauth.signIn(
        authUrl: start.authUrl,
        expectedState: start.state,
        redirectUri: redirectUri,
      );

      final exchanged = await repo.completeAuth(
        code: code,
        redirectUri: redirectUri,
      );
      final exchangeOk = exchanged.fold((_) => false, (_) => true);
      if (!exchangeOk) {
        state = ProductivityError(
          message: exchanged.fold((f) => f.message, (_) => ''),
        );
        return;
      }
      await refreshDigest();
    } on GoogleOAuthException catch (e) {
      state = ProductivityError(message: e.message);
    } catch (e) {
      state = ProductivityError(message: e.toString());
    }
  }

  /// Reloads the daily digest from the backend, then triage (non-fatal:
  /// a triage failure leaves the digest usable alone).
  Future<void> refreshDigest() async {
    final result = await ref
        .read(googleWorkspaceRepositoryProvider)
        .fetchDigest();
    result.fold(
      (failure) {
        // 401 (not connected) is a normal state, not an error surface.
        state = failure.message.contains('not connected')
            ? const ProductivityDisconnected()
            : ProductivityError(message: failure.message);
      },
      (digest) {
        // Progressive render: show the digest immediately, attach triage
        // when it lands. The old all-or-nothing await left the portal on
        // the Connecting spinner for the full triage duration.
        state = ProductivityConnected(digest: digest);
        unawaited(_attachTriage(digest));
      },
    );
  }

  /// Fetches triage and merges it into the connected state (non-fatal:
  /// failure leaves the digest visible alone).
  Future<void> _attachTriage(DailyDigest digest) async {
    final triageResult = await ref
        .read(googleWorkspaceRepositoryProvider)
        .fetchTriage();
    final triage = triageResult.fold<InboxTriage?>((_) => null, (t) => t);
    if (state is ProductivityConnected) {
      state = ProductivityConnected(digest: digest, triage: triage);
    }
  }

  /// Drafts a reply to an important message via the chat pipeline.
  /// The scaffold comes from the backend; the draft streams into the
  /// active chat session. Sending is a separate confirm-gated step
  /// (Phase 3) — this method never sends.
  Future<void> draftReply(TriagedMail mail) async {
    final current = state;
    if (current is! ProductivityConnected) return;

    final promptResult = await ref
        .read(googleWorkspaceRepositoryProvider)
        .draftReplyPrompt(mail);
    final prompt = promptResult.fold<String?>((_) => null, (v) => v);
    if (prompt == null) {
      state = ProductivityError(
        message: promptResult.fold((f) => f.message, (_) => 'Draft failed.'),
      );
      // Restore connected state behind the error copy.
      state = current;
      return;
    }

    ref.read(chatControllerProvider.notifier).sendPrompt(prompt, const []);
    // The streamed draft lands in chat; surface a pointer via state.
    state = ProductivityConnected(
      digest: current.digest,
      triage: current.triage,
    );
  }

  /// Sends a user-approved reply. Only ever called from the approval
  /// card's Confirm action — the backend additionally refuses unconfirmed
  /// writes, so there are two independent gates.
  Future<bool> sendApprovedReply({
    required String to,
    required String subject,
    required String body,
  }) async {
    final result = await ref
        .read(googleWorkspaceRepositoryProvider)
        .sendMail(to: to, subject: subject, body: body);
    return result.fold((_) => false, (_) => true);
  }

  /// Creates a user-approved calendar event (same double-gate as send).
  Future<bool> createApprovedEvent({
    required String summary,
    required String startIso,
    required String endIso,
    String? description,
  }) async {
    final result = await ref
        .read(googleWorkspaceRepositoryProvider)
        .createCalendarEvent(
          summary: summary,
          startIso: startIso,
          endIso: endIso,
          description: description,
        );
    return result.fold((_) => false, (_) => true);
  }

  /// Phase 0: one-time re-consent to full scopes (gmail.modify/calendar/drive).
  /// Reuses the loopback flow; refresh token is preserved by Google.
  Future<void> upgradeToFullAccess() async {
    await connectGoogleWorkspace(includeWriteScopes: true);
  }

  /// Whether stored tokens carry the full-CRUD grant.
  Future<bool> hasFullAccess() async {
    final result = await ref
        .read(googleWorkspaceRepositoryProvider)
        .hasFullAccess();
    return result.fold((_) => false, (v) => v);
  }

  // ── Gmail CRUD actions (immediate; only send is gated) ──

  Future<Either<Failure, ({List<MailSummary> messages, String? nextPageToken})>>
  searchMail({String? q, String? label, String? pageToken}) => ref
      .read(googleWorkspaceRepositoryProvider)
      .listMail(q: q, label: label, pageToken: pageToken);

  Future<Either<Failure, MailDetail>> openMail(String id) =>
      ref.read(googleWorkspaceRepositoryProvider).getMail(id);

  Future<bool> setMailStarred(String id, bool starred) async {
    final result = await ref
        .read(googleWorkspaceRepositoryProvider)
        .modifyMail(
          id,
          addLabelIds: starred ? const ['STARRED'] : const [],
          removeLabelIds: starred ? const [] : const ['STARRED'],
        );
    return result.fold((_) => false, (_) => true);
  }

  Future<bool> setMailRead(String id, bool read) async {
    final result = await ref
        .read(googleWorkspaceRepositoryProvider)
        .modifyMail(
          id,
          addLabelIds: read ? const [] : const ['UNREAD'],
          removeLabelIds: read ? const ['UNREAD'] : const [],
        );
    return result.fold((_) => false, (_) => true);
  }

  Future<bool> archiveMail(String id) async {
    final result = await ref
        .read(googleWorkspaceRepositoryProvider)
        .modifyMail(id, removeLabelIds: const ['INBOX']);
    return result.fold((_) => false, (_) => true);
  }

  Future<bool> trashMail(String id) async {
    final result = await ref
        .read(googleWorkspaceRepositoryProvider)
        .trashMail(id);
    return result.fold((_) => false, (_) => true);
  }

  // ── Calendar CRUD actions (immediate) ──

  Future<Either<Failure, List<WorkspaceCalendarEvent>>> listEvents({
    String? q,
  }) => ref.read(googleWorkspaceRepositoryProvider).listEvents(q: q);

  Future<bool> updateEvent(
    String id, {
    String? summary,
    String? startIso,
    String? endIso,
    String? description,
  }) async {
    final result = await ref
        .read(googleWorkspaceRepositoryProvider)
        .updateCalendarEvent(
          id,
          summary: summary,
          startIso: startIso,
          endIso: endIso,
          description: description,
        );
    return result.fold((_) => false, (_) => true);
  }

  Future<bool> deleteEvent(String id) async {
    final result = await ref
        .read(googleWorkspaceRepositoryProvider)
        .deleteCalendarEvent(id);
    return result.fold((_) => false, (_) => true);
  }

  // ── Drive CRUD actions (immediate) ──

  Future<Either<Failure, ({List<DriveFileItem> files, String? nextPageToken})>>
  searchDrive({String? q, String? pageToken}) => ref
      .read(googleWorkspaceRepositoryProvider)
      .listDriveFiles(q: q, pageToken: pageToken);

  Future<bool> createFolder(String name) async {
    final result = await ref
        .read(googleWorkspaceRepositoryProvider)
        .createDriveFolder(name: name);
    return result.fold((_) => false, (_) => true);
  }

  Future<bool> renameDriveFile(String id, String name) async {
    final result = await ref
        .read(googleWorkspaceRepositoryProvider)
        .renameDriveFile(id, name);
    return result.fold((_) => false, (_) => true);
  }

  Future<bool> uploadFile({
    required String name,
    required String contentBase64,
  }) async {
    final result = await ref
        .read(googleWorkspaceRepositoryProvider)
        .uploadDriveFile(name: name, contentBase64: contentBase64);
    return result.fold((_) => false, (_) => true);
  }

  Future<bool> trashDriveFile(String id) async {
    final result = await ref
        .read(googleWorkspaceRepositoryProvider)
        .trashDriveFile(id);
    return result.fold((_) => false, (_) => true);
  }

  // ── Triage rules ──

  Future<Either<Failure, TriageRules>> fetchRules() =>
      ref.read(googleWorkspaceRepositoryProvider).fetchTriageRules();

  Future<bool> saveRules(TriageRules rules) async {
    final result = await ref
        .read(googleWorkspaceRepositoryProvider)
        .saveTriageRules(rules);
    final ok = result.fold((_) => false, (_) => true);
    if (ok) unawaited(_attachTriageAfterRules());
    return ok;
  }

  Future<void> _attachTriageAfterRules() async {
    final current = state;
    if (current is ProductivityConnected) {
      await _attachTriage(current.digest);
    }
  }

  /// Revokes the backend-stored Google tokens and resets local state.
  Future<void> disconnect() async {
    state = const ProductivityDisconnected();
    unawaited(ref.read(googleWorkspaceRepositoryProvider).disconnect());
  }
}

/// Productivity portal state provider.
final productivityControllerProvider =
    NotifierProvider<ProductivityController, ProductivityState>(
      ProductivityController.new,
    );
