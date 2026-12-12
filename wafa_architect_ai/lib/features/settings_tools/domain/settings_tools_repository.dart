import '../../../core/error/either.dart';
import '../../../core/error/failures.dart';
import '../../engine/domain/agent_repository.dart';
import 'settings_tools_models.dart';

/// Live backend contract for the Settings workspace tooling panes:
/// Project Rules (WAFA.md) + RAG + brain, Flutter DevTools/release, and
/// token/cost telemetry.
abstract interface class SettingsToolsRepository {
  // ── Project rules, RAG, brain ─────────────────────────────────────────────
  Future<Either<Failure, ProjectRules>> fetchProjectRules(
    String root, {
    AgentCancellationToken? cancelToken,
  });

  Future<Either<Failure, Unit>> saveProjectRules({
    required String projectPath,
    required String content,
    AgentCancellationToken? cancelToken,
  });

  Future<Either<Failure, RuleGenerationResult>> generateProjectRules({
    required String projectPath,
    AgentCancellationToken? cancelToken,
  });

  Future<Either<Failure, RagSyncResult>> syncRag({
    required String projectPath,
    required String stack,
    bool fullReindex = false,
    AgentCancellationToken? cancelToken,
  });

  Future<Either<Failure, List<BrainInsight>>> fetchInsights({
    String stack = 'flutter',
    AgentCancellationToken? cancelToken,
  });

  Future<Either<Failure, Unit>> learn({
    required String topic,
    required String stack,
    String? projectPath,
    AgentCancellationToken? cancelToken,
  });

  // ── Flutter DevTools & release ────────────────────────────────────────────
  Future<Either<Failure, FlutterToolStatus>> fetchFlutterStatus({
    String? root,
    AgentCancellationToken? cancelToken,
  });

  Future<Either<Failure, SettingsActionResult>> connectFlutterDtd({
    required String projectPath,
    required String dtdUri,
    AgentCancellationToken? cancelToken,
  });

  Future<Either<Failure, SettingsActionResult>> hotReloadFlutter({
    required String projectPath,
    bool fullRestart = false,
    AgentCancellationToken? cancelToken,
  });

  Future<Either<Failure, SettingsActionResult>> auditFlutter({
    required String projectPath,
    required String mode,
    AgentCancellationToken? cancelToken,
  });

  Future<Either<Failure, SettingsActionResult>> configurePermissions({
    required String projectPath,
    required List<String> permissions,
    AgentCancellationToken? cancelToken,
  });

  Future<Either<Failure, SettingsActionResult>> runGoldenQa({
    required String projectPath,
    bool updateGoldens = false,
    AgentCancellationToken? cancelToken,
  });

  Future<Either<Failure, SettingsActionResult>> prepareRelease({
    required String projectPath,
    required String bumpType,
    String? appName,
    AgentCancellationToken? cancelToken,
  });

  // ── Token & cost telemetry ────────────────────────────────────────────────
  Future<Either<Failure, UsageAnalytics>> fetchUsage({
    String? projectPath,
    String? sessionId,
    AgentCancellationToken? cancelToken,
  });

  Future<Either<Failure, Unit>> resetUsage({
    AgentCancellationToken? cancelToken,
  });
}
