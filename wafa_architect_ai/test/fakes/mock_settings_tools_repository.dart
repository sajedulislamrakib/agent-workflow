import 'package:wafa_architect_ai/core/error/either.dart';
import 'package:wafa_architect_ai/core/error/failures.dart';
import 'package:wafa_architect_ai/features/engine/domain/agent_repository.dart';
import 'package:wafa_architect_ai/features/settings_tools/domain/settings_tools_models.dart';
import 'package:wafa_architect_ai/features/settings_tools/domain/settings_tools_repository.dart';

/// Deterministic offline-first settings-tools repository for tests/sessions.
class MockSettingsToolsRepository implements SettingsToolsRepository {
  MockSettingsToolsRepository({
    ProjectRules? rules,
    List<BrainInsight>? insights,
    FlutterToolStatus? flutterStatus,
    UsageAnalytics? usage,
  })  : _rules = rules ?? const ProjectRules(exists: true, filePath: 'WAFA.md', content: '# WAFA rules\n'),
        _insights = [...?insights],
        _flutterStatus = flutterStatus ??
            const FlutterToolStatus(
              dartMcpAvailable: true,
              fvmDetected: true,
              sdkPath: '/opt/flutter',
              availableMcpTools: [
                'flutter_hot_reload',
                'flutter_audit',
                'flutter_golden_qa',
              ],
            ),
        _usage = usage ??
            const UsageAnalytics(
              totals: UsageTotals(
                inputTokens: 12000,
                outputTokens: 3400,
                totalTokens: 15400,
                estimatedCostUsd: 0.42,
                callCount: 9,
              ),
              byModel: [
                ModelUsage(
                  modelId: 'local-ollama',
                  modelName: 'qwen2.5-coder:7b',
                  totalTokens: 9000,
                  estimatedCostUsd: 0,
                  calls: 6,
                ),
              ],
              byProject: [
                ProjectUsage(
                  projectPath: '/Users/me/proj',
                  totalTokens: 15400,
                  estimatedCostUsd: 0.42,
                ),
              ],
              recentLogs: [
                UsageLog(
                  id: 'log-1',
                  role: 'backend',
                  modelId: 'local-ollama',
                  modelName: 'qwen2.5-coder:7b',
                  inputTokens: 1200,
                  outputTokens: 300,
                  estimatedCostUsd: 0,
                ),
              ],
            );

  ProjectRules _rules;
  final List<BrainInsight> _insights;
  FlutterToolStatus _flutterStatus;
  UsageAnalytics _usage;
  int _learnSeq = 0;

  ProjectRules get rules => _rules;
  UsageAnalytics get usage => _usage;

  @override
  Future<Either<Failure, ProjectRules>> fetchProjectRules(
    String root, {
    AgentCancellationToken? cancelToken,
  }) async =>
      Right(_rules);

  @override
  Future<Either<Failure, Unit>> saveProjectRules({
    required String projectPath,
    required String content,
    AgentCancellationToken? cancelToken,
  }) async {
    _rules = ProjectRules(exists: true, filePath: 'WAFA.md', content: content);
    return const Right(unit);
  }

  @override
  Future<Either<Failure, RuleGenerationResult>> generateProjectRules({
    required String projectPath,
    AgentCancellationToken? cancelToken,
  }) async {
    const generated = '# WAFA.md (generated)\n\n## Architecture\nDetect stack and follow it.\n';
    _rules = const ProjectRules(
      exists: true,
      filePath: 'WAFA.md',
      content: generated,
    );
    return const Right(
      RuleGenerationResult(filePath: 'WAFA.md', content: generated),
    );
  }

  @override
  Future<Either<Failure, RagSyncResult>> syncRag({
    required String projectPath,
    required String stack,
    bool fullReindex = false,
    AgentCancellationToken? cancelToken,
  }) async =>
      Right(
        RagSyncResult(
          indexedFiles: fullReindex ? 14 : 3,
          skippedFiles: 1,
          message: 'Synced $stack context',
        ),
      );

  @override
  Future<Either<Failure, List<BrainInsight>>> fetchInsights({
    String stack = 'flutter',
    AgentCancellationToken? cancelToken,
  }) async =>
      Right(List.unmodifiable(_insights));

  @override
  Future<Either<Failure, Unit>> learn({
    required String topic,
    required String stack,
    String? projectPath,
    AgentCancellationToken? cancelToken,
  }) async {
    _learnSeq += 1;
    _insights.insert(
      0,
      BrainInsight(
        id: 'insight-$_learnSeq',
        topic: topic,
        stack: stack,
        summary: 'Mock insight for $topic',
        sourceUrls: const ['https://example.dev/docs'],
      ),
    );
    return const Right(unit);
  }

  @override
  Future<Either<Failure, FlutterToolStatus>> fetchFlutterStatus({
    String? root,
    AgentCancellationToken? cancelToken,
  }) async =>
      Right(_flutterStatus);

  @override
  Future<Either<Failure, SettingsActionResult>> connectFlutterDtd({
    required String projectPath,
    required String dtdUri,
    AgentCancellationToken? cancelToken,
  }) async {
    _flutterStatus = FlutterToolStatus(
      dartMcpAvailable: _flutterStatus.dartMcpAvailable,
      fvmDetected: _flutterStatus.fvmDetected,
      sdkPath: _flutterStatus.sdkPath,
      activeDtdUri: dtdUri,
      availableMcpTools: _flutterStatus.availableMcpTools,
    );
    return Right(
      SettingsActionResult(
        message: 'Connected to $dtdUri',
        details: [dtdUri],
      ),
    );
  }

  @override
  Future<Either<Failure, SettingsActionResult>> hotReloadFlutter({
    required String projectPath,
    bool fullRestart = false,
    AgentCancellationToken? cancelToken,
  }) async =>
      Right(
        SettingsActionResult(
          message: fullRestart ? 'Hot restart complete' : 'Hot reload complete',
        ),
      );

  @override
  Future<Either<Failure, SettingsActionResult>> auditFlutter({
    required String projectPath,
    required String mode,
    AgentCancellationToken? cancelToken,
  }) async =>
      Right(
        SettingsActionResult(
          message: 'Audit ($mode) complete',
          details: const ['patchedFiles: 0'],
        ),
      );

  @override
  Future<Either<Failure, SettingsActionResult>> configurePermissions({
    required String projectPath,
    required List<String> permissions,
    AgentCancellationToken? cancelToken,
  }) async =>
      Right(SettingsActionResult(details: permissions));

  @override
  Future<Either<Failure, SettingsActionResult>> runGoldenQa({
    required String projectPath,
    bool updateGoldens = false,
    AgentCancellationToken? cancelToken,
  }) async =>
      Right(
        SettingsActionResult(
          message: updateGoldens ? 'Goldens updated' : 'Golden QA passed',
        ),
      );

  @override
  Future<Either<Failure, SettingsActionResult>> prepareRelease({
    required String projectPath,
    required String bumpType,
    String? appName,
    AgentCancellationToken? cancelToken,
  }) async =>
      Right(
        SettingsActionResult(
          message: 'Release prepared ($bumpType)',
          details: const ['filesCreated: release-notes.md'],
        ),
      );

  @override
  Future<Either<Failure, UsageAnalytics>> fetchUsage({
    String? projectPath,
    String? sessionId,
    AgentCancellationToken? cancelToken,
  }) async =>
      Right(_usage);

  @override
  Future<Either<Failure, Unit>> resetUsage({
    AgentCancellationToken? cancelToken,
  }) async {
    _usage = const UsageAnalytics();
    return const Right(unit);
  }
}
