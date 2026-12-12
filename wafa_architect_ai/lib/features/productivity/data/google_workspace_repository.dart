import 'package:dio/dio.dart';

import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_failure_mapper.dart';
import '../../../core/network/json_parsing.dart';
import '../domain/google_workspace_models.dart';
import '../domain/workspace_auth_repository.dart';

/// `Dio`-backed Google Workspace repository for `/api/integrations/*`.
class GoogleWorkspaceRepository implements WorkspaceAuthRepository {
  GoogleWorkspaceRepository({required this._dio});

  final Dio _dio;

  @override
  Future<Either<Failure, bool>> isConnected() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.integrations);
      final json = asJsonMapOrEmpty(response.data);
      final google = json[ApiEndpoints.keyGoogle];
      if (google is Map) {
        final connected = google[ApiEndpoints.keyConnected];
        return Right(connected == true);
      }
      return const Right(false);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> saveConfig({
    required String clientId,
    required String clientSecret,
  }) async {
    try {
      await _dio.post<dynamic>(
        ApiEndpoints.googleConfig,
        data: {
          ApiEndpoints.keyClientId: clientId,
          ApiEndpoints.keyClientSecret: clientSecret,
        },
      );
      return const Right(unit);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, bool>> isConfigured() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.googleConfig);
      final json = asJsonMapOrEmpty(response.data);
      return Right(json[ApiEndpoints.keyConfigured] == true);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, ({String authUrl, String state})>> startAuth({
    required String redirectUri,
    bool includeWriteScopes = false,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.googleOauthStart,
        data: {
          ApiEndpoints.keyRedirectUri: redirectUri,
          if (includeWriteScopes) ApiEndpoints.keyIncludeWriteScopes: true,
        },
      );
      final json = asJsonMapOrEmpty(response.data);
      final authUrl = json[ApiEndpoints.keyAuthUrl];
      final state = json[ApiEndpoints.keyState];
      if (authUrl is! String || authUrl.isEmpty) {
        return const Left(
          ParseFailure(message: 'OAuth start returned no authUrl.'),
        );
      }
      return Right((authUrl: authUrl, state: state is String ? state : ''));
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> completeAuth({
    required String code,
    required String redirectUri,
    String? verifier,
  }) async {
    try {
      await _dio.get<dynamic>(
        ApiEndpoints.googleOauthCallback,
        queryParameters: {
          ApiEndpoints.keyCode: code,
          ApiEndpoints.keyRedirectUri: redirectUri,
          if (verifier != null && verifier.isNotEmpty)
            ApiEndpoints.keyVerifier: verifier,
        },
      );
      return const Right(unit);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, DailyDigest>> fetchDigest() async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.googleDigest,
        options: Options(
          receiveTimeout: ApiEndpoints.interactiveReceiveTimeout,
        ),
      );
      final json = asJsonMapOrEmpty(response.data);
      return Right(_digestFromJson(json));
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, InboxTriage>> fetchTriage() async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.googleTriage,
        options: Options(
          receiveTimeout: ApiEndpoints.interactiveReceiveTimeout,
        ),
      );
      final json = asJsonMapOrEmpty(response.data);
      return Right(
        InboxTriage(
          important: _mailList(json[ApiEndpoints.keyImportant]),
          other: _mailList(json[ApiEndpoints.keyOther]),
        ),
      );
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, String>> draftReplyPrompt(TriagedMail mail) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.googleMailDraft,
        data: {
          ApiEndpoints.keyFrom: mail.from,
          ApiEndpoints.keySubject: mail.subject,
          ApiEndpoints.keySnippet: mail.snippet,
        },
      );
      final json = asJsonMapOrEmpty(response.data);
      final prompt = json[ApiEndpoints.keyPrompt];
      if (prompt is! String || prompt.isEmpty) {
        return const Left(
          ParseFailure(message: 'Mail-draft endpoint returned no prompt.'),
        );
      }
      return Right(prompt);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  List<TriagedMail> _mailList(Object? value) {
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map((m) => _triagedFromJson(m.cast<String, dynamic>()))
        .whereType<TriagedMail>()
        .toList();
  }

  TriagedMail? _triagedFromJson(Map<String, dynamic> json) {
    final id = json[ApiEndpoints.keyId];
    if (id is! String) return null;
    final from = json[ApiEndpoints.keyFrom];
    final subject = json[ApiEndpoints.keySubject];
    final snippet = json[ApiEndpoints.keySnippet];
    final reasons = json[ApiEndpoints.keyReasons];
    return TriagedMail(
      id: id,
      from: from is String ? from : '',
      subject: subject is String ? subject : '(no subject)',
      snippet: snippet is String ? snippet : '',
      isStarred: json[ApiEndpoints.keyIsStarred] == true,
      reasons: reasons is List
          ? reasons.whereType<String>().toList()
          : const [],
    );
  }

  @override
  Future<Either<Failure, Unit>> sendMail({
    required String to,
    required String subject,
    required String body,
  }) async {
    try {
      await _dio.post<dynamic>(
        ApiEndpoints.googleMailSend,
        data: {
          ApiEndpoints.keyTo: to,
          ApiEndpoints.keySubject: subject,
          ApiEndpoints.keyBody: body,
          // Approval UI confirmed — the only path that sets this.
          ApiEndpoints.keyConfirmed: true,
        },
      );
      return const Right(unit);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> createCalendarEvent({
    required String summary,
    required String startIso,
    required String endIso,
    String? description,
  }) async {
    try {
      await _dio.post<dynamic>(
        ApiEndpoints.googleCalendarEvents,
        data: {
          ApiEndpoints.keySummary: summary,
          ApiEndpoints.keyStartIso: startIso,
          ApiEndpoints.keyEndIso: endIso,
          if (description != null && description.isNotEmpty)
            ApiEndpoints.keyDescription: description,
        },
      );
      return const Right(unit);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  Options get _interactive =>
      Options(receiveTimeout: ApiEndpoints.interactiveReceiveTimeout);

  @override
  Future<Either<Failure, bool>> hasFullAccess() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.integrations);
      final json = asJsonMapOrEmpty(response.data);
      final google = json[ApiEndpoints.keyGoogle];
      if (google is Map) {
        return Right(google[ApiEndpoints.keyFullAccess] == true);
      }
      return const Right(false);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  // ── Gmail CRUD ─────────────────────────────────────────────────────────────

  @override
  Future<Either<Failure, ({List<MailSummary> messages, String? nextPageToken})>>
  listMail({
    String? q,
    String? label,
    int maxResults = 25,
    String? pageToken,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.googleMail,
        queryParameters: {
          if (q != null && q.isNotEmpty) ApiEndpoints.keyQ: q,
          if (label != null && label.isNotEmpty) ApiEndpoints.keyLabel: label,
          ApiEndpoints.keyMaxResults: maxResults,
          if (pageToken != null && pageToken.isNotEmpty)
            ApiEndpoints.keyPageToken: pageToken,
        },
        options: _interactive,
      );
      final json = asJsonMapOrEmpty(response.data);
      final raw = json[ApiEndpoints.keyMessages];
      final messages = raw is List
          ? raw
                .whereType<Map>()
                .map((m) => _mailFromJson(m.cast<String, dynamic>()))
                .whereType<MailSummary>()
                .toList()
          : const <MailSummary>[];
      final next = json[ApiEndpoints.keyNextPageToken];
      return Right((
        messages: messages,
        nextPageToken: next is String ? next : null,
      ));
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, MailDetail>> getMail(String id) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.googleMailById(id),
        options: _interactive,
      );
      final json = asJsonMapOrEmpty(response.data);
      final summary = _mailFromJson(json);
      if (summary == null) {
        return const Left(ParseFailure(message: 'Message not found.'));
      }
      final body = json[ApiEndpoints.keyBodyText];
      return Right(
        MailDetail(
          id: summary.id,
          from: summary.from,
          to: summary.to,
          subject: summary.subject,
          date: summary.date,
          snippet: summary.snippet,
          isStarred: summary.isStarred,
          isUnread: summary.isUnread,
          body: body is String ? body : '',
        ),
      );
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> modifyMail(
    String id, {
    List<String> addLabelIds = const [],
    List<String> removeLabelIds = const [],
  }) async {
    try {
      await _dio.post<dynamic>(
        ApiEndpoints.googleMailModify(id),
        data: {
          if (addLabelIds.isNotEmpty) ApiEndpoints.keyAddLabelIds: addLabelIds,
          if (removeLabelIds.isNotEmpty)
            ApiEndpoints.keyRemoveLabelIds: removeLabelIds,
        },
        options: _interactive,
      );
      return const Right(unit);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> trashMail(String id) async {
    try {
      await _dio.post<dynamic>(
        ApiEndpoints.googleMailTrash(id),
        options: _interactive,
      );
      return const Right(unit);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  MailSummary? _mailFromJson(Map<String, dynamic> json) {
    final id = json[ApiEndpoints.keyId];
    if (id is! String) return null;
    String str(String key) {
      final v = json[key];
      return v is String ? v : '';
    }

    return MailSummary(
      id: id,
      from: str(ApiEndpoints.keyFrom),
      to: str(ApiEndpoints.keyTo),
      subject: str(ApiEndpoints.keySubject).isEmpty
          ? '(no subject)'
          : str(ApiEndpoints.keySubject),
      date: str(ApiEndpoints.keyDate),
      snippet: str(ApiEndpoints.keySnippet),
      isStarred: json[ApiEndpoints.keyIsStarred] == true,
      isUnread: json[ApiEndpoints.keyIsUnread] == true,
    );
  }

  // ── Calendar CRUD ──────────────────────────────────────────────────────────

  @override
  Future<Either<Failure, List<WorkspaceCalendarEvent>>> listEvents({
    String? timeMin,
    String? timeMax,
    String? q,
  }) async {
    try {
      final query = <String, dynamic>{};
      if (timeMin != null) query[ApiEndpoints.keyTimeMin] = timeMin;
      if (timeMax != null) query[ApiEndpoints.keyTimeMax] = timeMax;
      if (q != null && q.isNotEmpty) query[ApiEndpoints.keyQ] = q;
      final response = await _dio.get<dynamic>(
        ApiEndpoints.googleCalendarEvents,
        queryParameters: query,
        options: _interactive,
      );
      final json = asJsonMapOrEmpty(response.data);
      final raw = json[ApiEndpoints.keyEvents];
      final events = raw is List
          ? raw
                .whereType<Map>()
                .map((m) => _eventFromJson(m.cast<String, dynamic>()))
                .whereType<WorkspaceCalendarEvent>()
                .toList()
          : const <WorkspaceCalendarEvent>[];
      return Right(events);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> updateCalendarEvent(
    String id, {
    String? summary,
    String? startIso,
    String? endIso,
    String? description,
  }) async {
    try {
      await _dio.patch<dynamic>(
        ApiEndpoints.googleCalendarEventById(id),
        data: _eventPatchBody(
          summary: summary,
          startIso: startIso,
          endIso: endIso,
          description: description,
        ),
        options: _interactive,
      );
      return const Right(unit);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteCalendarEvent(String id) async {
    try {
      await _dio.delete<dynamic>(
        ApiEndpoints.googleCalendarEventById(id),
        options: _interactive,
      );
      return const Right(unit);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  Map<String, dynamic> _eventPatchBody({
    String? summary,
    String? startIso,
    String? endIso,
    String? description,
  }) {
    final body = <String, dynamic>{};
    if (summary != null && summary.isNotEmpty) {
      body[ApiEndpoints.keySummary] = summary;
    }
    if (startIso != null) body[ApiEndpoints.keyStartIso] = startIso;
    if (endIso != null) body[ApiEndpoints.keyEndIso] = endIso;
    if (description != null) body[ApiEndpoints.keyDescription] = description;
    return body;
  }

  WorkspaceCalendarEvent? _eventFromJson(Map<String, dynamic> json) {
    final id = json[ApiEndpoints.keyId];
    if (id is! String) return null;
    String str(String key) {
      final v = json[key];
      return v is String ? v : '';
    }

    final link = json[ApiEndpoints.keyHtmlLink];
    return WorkspaceCalendarEvent(
      id: id,
      summary: str(ApiEndpoints.keySummary).isEmpty
          ? '(no title)'
          : str(ApiEndpoints.keySummary),
      description: str(ApiEndpoints.keyDescription),
      startIso: str(ApiEndpoints.keyStartIso),
      endIso: str(ApiEndpoints.keyEndIso),
      htmlLink: link is String ? link : null,
    );
  }

  // ── Drive CRUD ─────────────────────────────────────────────────────────────

  @override
  Future<Either<Failure, ({List<DriveFileItem> files, String? nextPageToken})>>
  listDriveFiles({String? q, String? pageToken}) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.googleDriveFiles,
        queryParameters: {
          if (q != null && q.isNotEmpty) ApiEndpoints.keyQ: q,
          if (pageToken != null && pageToken.isNotEmpty)
            ApiEndpoints.keyPageToken: pageToken,
        },
        options: _interactive,
      );
      final json = asJsonMapOrEmpty(response.data);
      final raw = json[ApiEndpoints.keyFiles];
      final files = raw is List
          ? raw
                .whereType<Map>()
                .map((m) => _driveFromJson(m.cast<String, dynamic>()))
                .whereType<DriveFileItem>()
                .toList()
          : const <DriveFileItem>[];
      final next = json[ApiEndpoints.keyNextPageToken];
      return Right((files: files, nextPageToken: next is String ? next : null));
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, DriveFileItem?>> createDriveFolder({
    required String name,
    String? parentId,
  }) async {
    try {
      final data = <String, dynamic>{ApiEndpoints.keyName: name};
      if (parentId != null && parentId.isNotEmpty) {
        data[ApiEndpoints.keyParentId] = parentId;
      }
      final response = await _dio.post<dynamic>(
        ApiEndpoints.googleDriveFolders,
        data: data,
        options: _interactive,
      );
      final json = asJsonMapOrEmpty(response.data);
      final file = json[ApiEndpoints.keyFile];
      return Right(
        file is Map ? _driveFromJson(file.cast<String, dynamic>()) : null,
      );
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, DriveFileItem?>> renameDriveFile(
    String id,
    String name,
  ) async {
    try {
      final response = await _dio.patch<dynamic>(
        ApiEndpoints.googleDriveFileById(id),
        data: {ApiEndpoints.keyName: name},
        options: _interactive,
      );
      final json = asJsonMapOrEmpty(response.data);
      final file = json[ApiEndpoints.keyFile];
      return Right(
        file is Map ? _driveFromJson(file.cast<String, dynamic>()) : null,
      );
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> trashDriveFile(String id) async {
    try {
      await _dio.delete<dynamic>(
        ApiEndpoints.googleDriveFileById(id),
        options: _interactive,
      );
      return const Right(unit);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, DriveFileItem?>> uploadDriveFile({
    required String name,
    required String contentBase64,
    String? mimeType,
    String? parentId,
  }) async {
    try {
      final data = <String, dynamic>{
        ApiEndpoints.keyName: name,
        ApiEndpoints.keyContentBase64: contentBase64,
      };
      if (mimeType != null) data[ApiEndpoints.keyMimeType] = mimeType;
      if (parentId != null && parentId.isNotEmpty) {
        data[ApiEndpoints.keyParentId] = parentId;
      }
      final response = await _dio.post<dynamic>(
        ApiEndpoints.googleDriveUpload,
        data: data,
        options: Options(
          receiveTimeout: const Duration(seconds: 60),
          sendTimeout: const Duration(seconds: 60),
        ),
      );
      final json = asJsonMapOrEmpty(response.data);
      final file = json[ApiEndpoints.keyFile];
      return Right(
        file is Map ? _driveFromJson(file.cast<String, dynamic>()) : null,
      );
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  DriveFileItem? _driveFromJson(Map<String, dynamic> json) {
    final id = json[ApiEndpoints.keyId];
    if (id is! String) return null;
    String? nullableStr(String key) {
      final v = json[key];
      return v is String ? v : null;
    }

    return DriveFileItem(
      id: id,
      name: nullableStr(ApiEndpoints.keyName) ?? '(untitled)',
      mimeType: nullableStr(ApiEndpoints.keyMimeType) ?? '',
      modifiedTime: nullableStr(ApiEndpoints.keyModifiedTime),
      size: nullableStr(ApiEndpoints.keySize),
      webViewLink: nullableStr(ApiEndpoints.keyWebViewLink),
      trashed: json[ApiEndpoints.keyTrashed] == true,
    );
  }

  // ── Triage rules ───────────────────────────────────────────────────────────

  @override
  Future<Either<Failure, TriageRules>> fetchTriageRules() async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.googleTriageRules,
        options: _interactive,
      );
      final json = asJsonMapOrEmpty(response.data);
      final rules = json[ApiEndpoints.keyRules];
      if (rules is Map) {
        final r = rules.cast<String, dynamic>();
        return Right(
          TriageRules(
            clientDomains:
                (r[ApiEndpoints.keyClientDomains] as List?)
                    ?.whereType<String>()
                    .toList() ??
                const [],
            keywords:
                (r[ApiEndpoints.keyKeywords] as List?)
                    ?.whereType<String>()
                    .toList() ??
                const [],
          ),
        );
      }
      return const Right(TriageRules(clientDomains: [], keywords: []));
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> saveTriageRules(TriageRules rules) async {
    try {
      await _dio.put<dynamic>(
        ApiEndpoints.googleTriageRules,
        data: {
          ApiEndpoints.keyClientDomains: rules.clientDomains,
          ApiEndpoints.keyKeywords: rules.keywords,
        },
        options: _interactive,
      );
      return const Right(unit);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> disconnect() async {
    try {
      await _dio.delete<dynamic>(ApiEndpoints.googleDisconnect);
      return const Right(unit);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  DailyDigest _digestFromJson(Map<String, dynamic> json) {
    List<String> strings(Object? value) =>
        value is List ? value.whereType<String>().toList() : const [];
    final count = json[ApiEndpoints.keyUnreadEmailCount];
    final fetched = json[ApiEndpoints.keyFetchedAt];
    return DailyDigest(
      unreadEmailCount: count is int ? count : 0,
      recentEmails: strings(json[ApiEndpoints.keyRecentEmails]),
      upcomingEvents: strings(json[ApiEndpoints.keyUpcomingEvents]),
      recentFiles: strings(json[ApiEndpoints.keyRecentFiles]),
      fetchedAt: fetched is String ? DateTime.tryParse(fetched) : null,
    );
  }
}
