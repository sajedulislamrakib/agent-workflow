import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafa_architect_ai/core/error/either.dart';
import 'package:wafa_architect_ai/core/error/failures.dart';
import 'package:wafa_architect_ai/core/theme/wafa_theme.dart';
import 'package:wafa_architect_ai/features/productivity/application/productivity_controller.dart';
import 'package:wafa_architect_ai/features/productivity/domain/google_workspace_models.dart';
import 'package:wafa_architect_ai/features/productivity/domain/workspace_auth_repository.dart';
import 'package:wafa_architect_ai/features/productivity/presentation/productivity_screen.dart';
import 'package:wafa_architect_ai/features/sessions/application/sessions_controller.dart';

import 'fakes/mock_session_repository.dart';

/// Phase 2 triage UI: important mail renders with reason chips + draft
/// action; empty important list stays honest.
void main() {
  testWidgets('shows important mail with reasons and draft action', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1100, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final controller = _FixedProductivity(
      ProductivityConnected(
        digest: DailyDigest.empty,
        triage: const InboxTriage(
          important: [
            TriagedMail(
              id: 'm1',
              from: 'billing@acme.com',
              subject: 'Invoice #42 overdue',
              snippet: 'Please pay invoice 42 by Friday.',
              isStarred: true,
              reasons: ['starred', 'client domain (acme.com)'],
            ),
          ],
          other: [
            TriagedMail(
              id: 'm2',
              from: 'news@elsewhere.com',
              subject: 'Weekly newsletter',
              snippet: '...',
              isStarred: false,
              reasons: [],
            ),
          ],
        ),
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          productivityControllerProvider.overrideWith(() => controller),
          googleWorkspaceRepositoryProvider.overrideWithValue(
            const _HermeticWorkspaceRepository(),
          ),
          sessionRepositoryProvider.overrideWithValue(
            const MockSessionRepository(),
          ),
        ],
        child: MaterialApp(
          theme: buildWafaTheme(),
          home: const ProductivityScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Good morning'), findsOneWidget);
    expect(find.textContaining('important mail waiting'), findsOneWidget);
    expect(find.textContaining('Important mail (1)'), findsOneWidget);
    expect(find.text('Invoice #42 overdue'), findsOneWidget);
    expect(find.text('starred'), findsOneWidget);
    expect(find.text('client domain (acme.com)'), findsOneWidget);
    expect(find.text('Draft reply'), findsOneWidget);
    // Stat card detail and hero header both report the other-unread count.
    expect(find.textContaining('1 other unread'), findsNWidgets(2));
  });

  testWidgets('empty important list is honest, never fabricated', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1100, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final controller = _FixedProductivity(
      const ProductivityConnected(
        digest: DailyDigest.empty,
        triage: InboxTriage(important: [], other: []),
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          productivityControllerProvider.overrideWith(() => controller),
          googleWorkspaceRepositoryProvider.overrideWithValue(
            const _HermeticWorkspaceRepository(),
          ),
          sessionRepositoryProvider.overrideWithValue(
            const MockSessionRepository(),
          ),
        ],
        child: MaterialApp(
          theme: buildWafaTheme(),
          home: const ProductivityScreen(),
        ),
      ),
    );
    await tester.pump();

    // Empty hero is a compact all-clear line (no "(0)" header, by design).
    expect(find.textContaining('All clear'), findsOneWidget);
    expect(find.textContaining('Nothing important right now'), findsNothing);
    expect(find.text('Draft reply'), findsNothing);
  });
}

class _FixedProductivity extends ProductivityController {
  _FixedProductivity(this._state);
  final ProductivityState _state;

  @override
  ProductivityState build() => _state;
}

/// Hermetic workspace repo: workspace sections auto-load on mount; in
/// tests every read resolves immediately to empty/honest values.
class _HermeticWorkspaceRepository implements WorkspaceAuthRepository {
  const _HermeticWorkspaceRepository();

  @override
  Future<Either<Failure, bool>> isConnected() async => const Right(true);
  @override
  Future<Either<Failure, Unit>> saveConfig({
    required String clientId,
    required String clientSecret,
  }) async => const Right(unit);
  @override
  Future<Either<Failure, bool>> isConfigured() async => const Right(true);
  @override
  Future<Either<Failure, ({String authUrl, String state})>> startAuth({
    required String redirectUri,
    bool includeWriteScopes = false,
  }) async => const Right((authUrl: '', state: ''));
  @override
  Future<Either<Failure, Unit>> completeAuth({
    required String code,
    required String redirectUri,
    String? verifier,
  }) async => const Right(unit);
  @override
  Future<Either<Failure, DailyDigest>> fetchDigest() async =>
      const Right(DailyDigest.empty);
  @override
  Future<Either<Failure, InboxTriage>> fetchTriage() async =>
      const Right(InboxTriage(important: [], other: []));
  @override
  Future<Either<Failure, String>> draftReplyPrompt(TriagedMail mail) async =>
      const Right('');
  @override
  Future<Either<Failure, Unit>> sendMail({
    required String to,
    required String subject,
    required String body,
  }) async => const Right(unit);
  @override
  Future<Either<Failure, Unit>> createCalendarEvent({
    required String summary,
    required String startIso,
    required String endIso,
    String? description,
  }) async => const Right(unit);
  @override
  Future<Either<Failure, bool>> hasFullAccess() async => const Right(false);
  @override
  Future<Either<Failure, ({List<MailSummary> messages, String? nextPageToken})>>
  listMail({
    String? q,
    String? label,
    int maxResults = 25,
    String? pageToken,
  }) async => const Right((messages: [], nextPageToken: null));
  @override
  Future<Either<Failure, MailDetail>> getMail(String id) async =>
      const Left(ParseFailure(message: 'not in tests'));
  @override
  Future<Either<Failure, Unit>> modifyMail(
    String id, {
    List<String> addLabelIds = const [],
    List<String> removeLabelIds = const [],
  }) async => const Right(unit);
  @override
  Future<Either<Failure, Unit>> trashMail(String id) async => const Right(unit);
  @override
  Future<Either<Failure, List<WorkspaceCalendarEvent>>> listEvents({
    String? timeMin,
    String? timeMax,
    String? q,
  }) async => const Right([]);
  @override
  Future<Either<Failure, Unit>> updateCalendarEvent(
    String id, {
    String? summary,
    String? startIso,
    String? endIso,
    String? description,
  }) async => const Right(unit);
  @override
  Future<Either<Failure, Unit>> deleteCalendarEvent(String id) async =>
      const Right(unit);
  @override
  Future<Either<Failure, ({List<DriveFileItem> files, String? nextPageToken})>>
  listDriveFiles({String? q, String? pageToken}) async =>
      const Right((files: [], nextPageToken: null));
  @override
  Future<Either<Failure, DriveFileItem?>> createDriveFolder({
    required String name,
    String? parentId,
  }) async => const Right(null);
  @override
  Future<Either<Failure, DriveFileItem?>> renameDriveFile(
    String id,
    String name,
  ) async => const Right(null);
  @override
  Future<Either<Failure, Unit>> trashDriveFile(String id) async =>
      const Right(unit);
  @override
  Future<Either<Failure, DriveFileItem?>> uploadDriveFile({
    required String name,
    required String contentBase64,
    String? mimeType,
    String? parentId,
  }) async => const Right(null);
  @override
  Future<Either<Failure, TriageRules>> fetchTriageRules() async =>
      const Right(TriageRules(clientDomains: [], keywords: []));
  @override
  Future<Either<Failure, Unit>> saveTriageRules(TriageRules rules) async =>
      const Right(unit);
  @override
  Future<Either<Failure, Unit>> disconnect() async => const Right(unit);
}
