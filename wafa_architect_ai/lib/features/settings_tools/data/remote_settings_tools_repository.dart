import 'package:dio/dio.dart';

import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/cancel_token_binder.dart';
import '../../../core/network/dio_failure_mapper.dart';
import '../../../core/network/json_parsing.dart';
import '../../engine/domain/agent_repository.dart';
import '../domain/settings_tools_models.dart';
import '../domain/settings_tools_repository.dart';

/// `Dio`-backed [SettingsToolsRepository] for Project Rules/RAG, Flutter
/// DevTools & release, and token/cost telemetry endpoints.
class RemoteSettingsToolsRepository implements SettingsToolsRepository {
  RemoteSettingsToolsRepository({required this._dio});

  final Dio _dio;

  CancelToken? _token(AgentCancellationToken? handle) =>
      bindCancelToken(handle, reason: 'Settings operation stopped');

  Future<Either<Failure, Map<String, dynamic>>> _request(
    String method,
    String url, {
    Map<String, dynamic>? queryParameters,
    Object? data,
    AgentCancellationToken? cancelToken,
    required String code,
  }) async {
    try {
      final token = _token(cancelToken);
      final response = switch (method) {
        'POST' => await _dio.post<dynamic>(url, data: data, cancelToken: token),
        'PUT' => await _dio.put<dynamic>(url, data: data, cancelToken: token),
        'DELETE' => await _dio.delete<dynamic>(url, data: data, cancelToken: token),
        _ => await _dio.get<dynamic>(
            url,
            queryParameters: queryParameters,
            cancelToken: token,
          ),
      };
      final body = asJsonMapOrEmpty(response.data);
      final status = response.statusCode ?? 0;
      if (status < 200 || status >= 300) {
        return Left(
          ServerFailure(
            message: asString(
              body[ApiEndpoints.keyError] ?? body[ApiEndpoints.keyMessage],
              fallback: 'Engine returned HTTP $status',
            ),
            statusCode: status,
            code: 'HTTP_$status',
          ),
        );
      }
      return Right(body);
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    } catch (e) {
      return Left(ParseFailure(message: e.toString(), code: code));
    }
  }

  SettingsActionResult _actionResult(Map<String, dynamic> body) {
    final details = <String>[
      ...asStringList(body[ApiEndpoints.keyPatchedFiles]),
      ...asStringList(body[ApiEndpoints.keyFilesCreated]),
      ...asStringList(body[ApiEndpoints.keyPermissionsConfigured]),
    ];
    final message = body[ApiEndpoints.keyMessage] ??
        body[ApiEndpoints.keyError] ??
        body[ApiEndpoints.keySummary];
    return SettingsActionResult(
      ok: body[ApiEndpoints.keyOk] != false &&
          body[ApiEndpoints.keyConnected] != false,
      message: message?.toString(),
      details: details,
    );
  }

  // ── Project rules / RAG / brain ───────────────────────────────────────────

  @override
  Future<Either<Failure, ProjectRules>> fetchProjectRules(
    String root, {
    AgentCancellationToken? cancelToken,
  }) async {
    final result = await _request(
      'GET',
      ApiEndpoints.projectRules,
      queryParameters: {ApiEndpoints.keyRoot: root},
      cancelToken: cancelToken,
      code: 'RULES_FETCH',
    );
    return result.map(
      (body) => ProjectRules(
        exists: asBool(body[ApiEndpoints.keyExists]),
        filePath: asString(body[ApiEndpoints.keyFilePath]),
        content: asString(body[ApiEndpoints.keyContent]),
      ),
    );
  }

  @override
  Future<Either<Failure, Unit>> saveProjectRules({
    required String projectPath,
    required String content,
    AgentCancellationToken? cancelToken,
  }) async {
    final result = await _request(
      'PUT',
      ApiEndpoints.projectRules,
      data: {
        ApiEndpoints.keyProjectPath: projectPath,
        ApiEndpoints.keyContent: content,
      },
      cancelToken: cancelToken,
      code: 'RULES_SAVE',
    );
    return result.map((_) => unit);
  }

  @override
  Future<Either<Failure, RuleGenerationResult>> generateProjectRules({
    required String projectPath,
    AgentCancellationToken? cancelToken,
  }) async {
    final result = await _request(
      'POST',
      ApiEndpoints.projectRulesGenerate,
      data: {ApiEndpoints.keyProjectPath: projectPath},
      cancelToken: cancelToken,
      code: 'RULES_GENERATE',
    );
    return result.map(
      (body) => RuleGenerationResult(
        filePath: asString(body[ApiEndpoints.keyFilePath]),
        content: asString(body[ApiEndpoints.keyContent]),
        message: (body[ApiEndpoints.keyMessage] ?? body[ApiEndpoints.keySummary])
            ?.toString(),
      ),
    );
  }

  @override
  Future<Either<Failure, RagSyncResult>> syncRag({
    required String projectPath,
    required String stack,
    bool fullReindex = false,
    AgentCancellationToken? cancelToken,
  }) async {
    final result = await _request(
      'POST',
      ApiEndpoints.ragSync,
      data: {
        ApiEndpoints.keyProjectPath: projectPath,
        ApiEndpoints.keyStack: stack,
        ApiEndpoints.keyFullReindex: fullReindex,
      },
      cancelToken: cancelToken,
      code: 'RAG_SYNC',
    );
    return result.map(
      (body) => RagSyncResult(
        indexedFiles: asInt(body['indexedFiles'] ?? body['indexedCount']),
        skippedFiles: asInt(body['skippedFiles'] ?? body['skippedCount']),
        message: (body[ApiEndpoints.keyMessage] ?? body[ApiEndpoints.keySummary])
            ?.toString(),
      ),
    );
  }

  @override
  Future<Either<Failure, List<BrainInsight>>> fetchInsights({
    String stack = 'flutter',
    AgentCancellationToken? cancelToken,
  }) async {
    final result = await _request(
      'GET',
      ApiEndpoints.brainInsights,
      queryParameters: {ApiEndpoints.keyStack: stack},
      cancelToken: cancelToken,
      code: 'BRAIN_INSIGHTS',
    );
    return result.map(
      (body) => asObjectList(
        body[ApiEndpoints.keyInsights],
        (map) => BrainInsight(
          id: asString(map[ApiEndpoints.keyId]),
          topic: asString(map[ApiEndpoints.keyTopic]),
          stack: map[ApiEndpoints.keyStack] == null
              ? stack
              : asString(map[ApiEndpoints.keyStack]),
          summary: asString(map[ApiEndpoints.keySummary]),
          sourceUrls: asStringList(map[ApiEndpoints.keySourceUrls]),
          createdAt: map[ApiEndpoints.keyCreatedAt] as String?,
        ),
      ),
    );
  }

  @override
  Future<Either<Failure, Unit>> learn({
    required String topic,
    required String stack,
    String? projectPath,
    AgentCancellationToken? cancelToken,
  }) async {
    final result = await _request(
      'POST',
      ApiEndpoints.brainLearn,
      data: {
        ApiEndpoints.keyTopic: topic,
        ApiEndpoints.keyStack: stack,
        if (projectPath != null && projectPath.isNotEmpty)
          ApiEndpoints.keyProjectPath: projectPath,
      },
      cancelToken: cancelToken,
      code: 'BRAIN_LEARN',
    );
    return result.map((_) => unit);
  }

  // ── Flutter tools ─────────────────────────────────────────────────────────

  @override
  Future<Either<Failure, FlutterToolStatus>> fetchFlutterStatus({
    String? root,
    AgentCancellationToken? cancelToken,
  }) async {
    final result = await _request(
      'GET',
      ApiEndpoints.flutterStatus,
      queryParameters: {
        if (root != null && root.isNotEmpty) ApiEndpoints.keyRoot: root,
      },
      cancelToken: cancelToken,
      code: 'FLUTTER_STATUS',
    );
    return result.map(
      (body) => FlutterToolStatus(
        dartMcpAvailable: asBool(body[ApiEndpoints.keyDartMcpAvailable]),
        fvmDetected: asBool(body[ApiEndpoints.keyFvmDetected]),
        sdkPath: asString(body[ApiEndpoints.keySdkPath]),
        activeDtdUri: asString(body[ApiEndpoints.keyActiveDtdUri]),
        availableMcpTools:
            asStringList(body[ApiEndpoints.keyAvailableMcpTools]),
      ),
    );
  }

  @override
  Future<Either<Failure, SettingsActionResult>> connectFlutterDtd({
    required String projectPath,
    required String dtdUri,
    AgentCancellationToken? cancelToken,
  }) async {
    final result = await _request(
      'POST',
      ApiEndpoints.flutterDtdConnect,
      data: {
        ApiEndpoints.keyProjectPath: projectPath,
        ApiEndpoints.keyDtdUri: dtdUri,
      },
      cancelToken: cancelToken,
      code: 'FLUTTER_DTD_CONNECT',
    );
    return result.map(_actionResult);
  }

  @override
  Future<Either<Failure, SettingsActionResult>> hotReloadFlutter({
    required String projectPath,
    bool fullRestart = false,
    AgentCancellationToken? cancelToken,
  }) async {
    final result = await _request(
      'POST',
      ApiEndpoints.flutterHotReload,
      data: {
        ApiEndpoints.keyProjectPath: projectPath,
        ApiEndpoints.keyFullRestart: fullRestart,
      },
      cancelToken: cancelToken,
      code: 'FLUTTER_HOT_RELOAD',
    );
    return result.map(_actionResult);
  }

  @override
  Future<Either<Failure, SettingsActionResult>> auditFlutter({
    required String projectPath,
    required String mode,
    AgentCancellationToken? cancelToken,
  }) async {
    final result = await _request(
      'POST',
      ApiEndpoints.flutterAudit,
      data: {
        ApiEndpoints.keyProjectPath: projectPath,
        ApiEndpoints.keyMode: mode,
      },
      cancelToken: cancelToken,
      code: 'FLUTTER_AUDIT',
    );
    return result.map(_actionResult);
  }

  @override
  Future<Either<Failure, SettingsActionResult>> configurePermissions({
    required String projectPath,
    required List<String> permissions,
    AgentCancellationToken? cancelToken,
  }) async {
    final result = await _request(
      'POST',
      ApiEndpoints.blueprintsPermissions,
      data: {
        ApiEndpoints.keyProjectPath: projectPath,
        ApiEndpoints.keyPermissions: permissions,
      },
      cancelToken: cancelToken,
      code: 'PERMISSIONS_CONFIGURE',
    );
    return result.map(_actionResult);
  }

  @override
  Future<Either<Failure, SettingsActionResult>> runGoldenQa({
    required String projectPath,
    bool updateGoldens = false,
    AgentCancellationToken? cancelToken,
  }) async {
    final result = await _request(
      'POST',
      ApiEndpoints.flutterGoldenQa,
      data: {
        ApiEndpoints.keyProjectPath: projectPath,
        ApiEndpoints.keyUpdateGoldens: updateGoldens,
      },
      cancelToken: cancelToken,
      code: 'FLUTTER_GOLDEN_QA',
    );
    return result.map(_actionResult);
  }

  @override
  Future<Either<Failure, SettingsActionResult>> prepareRelease({
    required String projectPath,
    required String bumpType,
    String? appName,
    AgentCancellationToken? cancelToken,
  }) async {
    final result = await _request(
      'POST',
      ApiEndpoints.flutterReleasePrepare,
      data: {
        ApiEndpoints.keyProjectPath: projectPath,
        ApiEndpoints.keyBumpType: bumpType,
        if (appName != null && appName.isNotEmpty)
          ApiEndpoints.keyAppName: appName,
      },
      cancelToken: cancelToken,
      code: 'FLUTTER_RELEASE',
    );
    return result.map(_actionResult);
  }

  // ── Telemetry ─────────────────────────────────────────────────────────────

  @override
  Future<Either<Failure, UsageAnalytics>> fetchUsage({
    String? projectPath,
    String? sessionId,
    AgentCancellationToken? cancelToken,
  }) async {
    final result = await _request(
      'GET',
      ApiEndpoints.analyticsUsage,
      queryParameters: {
        if (projectPath != null && projectPath.isNotEmpty)
          ApiEndpoints.keyProjectPath: projectPath,
        if (sessionId != null && sessionId.isNotEmpty)
          ApiEndpoints.keySessionId: sessionId,
      },
      cancelToken: cancelToken,
      code: 'USAGE_FETCH',
    );
    return result.map(_parseUsage);
  }

  @override
  Future<Either<Failure, Unit>> resetUsage({
    AgentCancellationToken? cancelToken,
  }) async {
    final result = await _request(
      'DELETE',
      ApiEndpoints.analyticsUsage,
      cancelToken: cancelToken,
      code: 'USAGE_RESET',
    );
    return result.map((_) => unit);
  }

  UsageAnalytics _parseUsage(Map<String, dynamic> body) {
    final totals = asJsonMap(body[ApiEndpoints.keyTotals]);
    return UsageAnalytics(
      totals: totals == null
          ? const UsageTotals()
          : UsageTotals(
              inputTokens: asInt(totals[ApiEndpoints.keyInputTokens]),
              outputTokens: asInt(totals[ApiEndpoints.keyOutputTokens]),
              totalTokens: asInt(totals[ApiEndpoints.keyTotalTokens]),
              estimatedCostUsd:
                  asDouble(totals[ApiEndpoints.keyEstimatedCostUsd]),
              callCount: asInt(totals[ApiEndpoints.keyCallCount]),
            ),
      byModel: asObjectList(
        body[ApiEndpoints.keyByModel],
        (m) => ModelUsage(
          modelId: asString(m[ApiEndpoints.keyModelId]),
          modelName: asString(m[ApiEndpoints.keyModelName]),
          inputTokens: asInt(m[ApiEndpoints.keyInputTokens]),
          outputTokens: asInt(m[ApiEndpoints.keyOutputTokens]),
          totalTokens: asInt(m[ApiEndpoints.keyTotalTokens]),
          estimatedCostUsd: asDouble(m[ApiEndpoints.keyEstimatedCostUsd]),
          calls: asInt(m[ApiEndpoints.keyCalls]),
        ),
      ),
      byProject: asObjectList(
        body[ApiEndpoints.keyByProject],
        (m) => ProjectUsage(
          projectPath: asString(m[ApiEndpoints.keyProjectPath]),
          inputTokens: asInt(m[ApiEndpoints.keyInputTokens]),
          outputTokens: asInt(m[ApiEndpoints.keyOutputTokens]),
          totalTokens: asInt(m[ApiEndpoints.keyTotalTokens]),
          estimatedCostUsd: asDouble(m[ApiEndpoints.keyEstimatedCostUsd]),
        ),
      ),
      recentLogs: asObjectList(
        body[ApiEndpoints.keyRecentLogs],
        (m) => UsageLog(
          id: asString(m[ApiEndpoints.keyId]),
          sessionId: asString(m[ApiEndpoints.keySessionId]),
          projectPath: asString(m[ApiEndpoints.keyProjectPath]),
          role: asString(m[ApiEndpoints.keyRole]),
          modelId: asString(m[ApiEndpoints.keyModelId]),
          modelName: asString(m[ApiEndpoints.keyModelName]),
          inputTokens: asInt(m[ApiEndpoints.keyInputTokens]),
          outputTokens: asInt(m[ApiEndpoints.keyOutputTokens]),
          estimatedCostUsd: asDouble(m[ApiEndpoints.keyEstimatedCostUsd]),
          createdAt: m[ApiEndpoints.keyCreatedAt] as String?,
        ),
      ),
    );
  }
}