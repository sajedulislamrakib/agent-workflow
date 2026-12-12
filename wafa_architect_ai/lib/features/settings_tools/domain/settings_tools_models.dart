import 'package:flutter/foundation.dart';

/// WAFA.md project rules from `GET /api/project/rules`.
@immutable
class ProjectRules {
  const ProjectRules({
    this.exists = false,
    this.filePath = '',
    this.content = '',
  });

  final bool exists;
  final String filePath;
  final String content;
}

/// Result of `POST /api/project/rules/generate`.
@immutable
class RuleGenerationResult {
  const RuleGenerationResult({
    this.filePath = '',
    this.content = '',
    this.message,
  });

  final String filePath;
  final String content;
  final String? message;
}

/// Result of `POST /api/rag/sync`.
@immutable
class RagSyncResult {
  const RagSyncResult({
    this.indexedFiles = 0,
    this.skippedFiles = 0,
    this.message,
  });

  final int indexedFiles;
  final int skippedFiles;
  final String? message;
}

/// A learned knowledge-vault insight from `/api/brain/insights`.
@immutable
class BrainInsight {
  const BrainInsight({
    required this.id,
    required this.topic,
    this.stack = '',
    this.summary = '',
    this.sourceUrls = const [],
    this.createdAt,
  });

  final String id;
  final String topic;
  final String stack;
  final String summary;
  final List<String> sourceUrls;
  final String? createdAt;
}

/// Flutter toolchain / DTD status from `GET /api/flutter/status`.
@immutable
class FlutterToolStatus {
  const FlutterToolStatus({
    this.dartMcpAvailable = false,
    this.fvmDetected = false,
    this.sdkPath = '',
    this.activeDtdUri = '',
    this.availableMcpTools = const [],
  });

  final bool dartMcpAvailable;
  final bool fvmDetected;
  final String sdkPath;
  final String activeDtdUri;
  final List<String> availableMcpTools;

  bool get hasActiveDtd => activeDtdUri.trim().isNotEmpty;
}

/// Generic acknowledgement for Flutter tool actions (hot reload, audits,
/// permissions, golden QA, release preparation, ...).
@immutable
class SettingsActionResult {
  const SettingsActionResult({
    this.ok = true,
    this.message,
    this.details = const [],
  });

  final bool ok;
  final String? message;
  final List<String> details;
}

/// Cumulative token/cost totals from `GET /api/analytics/usage`.
@immutable
class UsageTotals {
  const UsageTotals({
    this.inputTokens = 0,
    this.outputTokens = 0,
    this.totalTokens = 0,
    this.estimatedCostUsd = 0,
    this.callCount = 0,
  });

  final int inputTokens;
  final int outputTokens;
  final int totalTokens;
  final double estimatedCostUsd;
  final int callCount;
}

/// Per-model usage row from `GET /api/analytics/usage`.
@immutable
class ModelUsage {
  const ModelUsage({
    required this.modelId,
    this.modelName = '',
    this.inputTokens = 0,
    this.outputTokens = 0,
    this.totalTokens = 0,
    this.estimatedCostUsd = 0,
    this.calls = 0,
  });

  final String modelId;
  final String modelName;
  final int inputTokens;
  final int outputTokens;
  final int totalTokens;
  final double estimatedCostUsd;
  final int calls;
}

/// Per-project usage row from `GET /api/analytics/usage`.
@immutable
class ProjectUsage {
  const ProjectUsage({
    required this.projectPath,
    this.inputTokens = 0,
    this.outputTokens = 0,
    this.totalTokens = 0,
    this.estimatedCostUsd = 0,
  });

  final String projectPath;
  final int inputTokens;
  final int outputTokens;
  final int totalTokens;
  final double estimatedCostUsd;
}

/// A single recent usage log entry from `GET /api/analytics/usage`.
@immutable
class UsageLog {
  const UsageLog({
    this.id = '',
    this.sessionId = '',
    this.projectPath = '',
    this.role = '',
    this.modelId = '',
    this.modelName = '',
    this.inputTokens = 0,
    this.outputTokens = 0,
    this.estimatedCostUsd = 0,
    this.createdAt,
  });

  final String id;
  final String sessionId;
  final String projectPath;
  final String role;
  final String modelId;
  final String modelName;
  final int inputTokens;
  final int outputTokens;
  final double estimatedCostUsd;
  final String? createdAt;
}

/// Full telemetry payload from `GET /api/analytics/usage`.
@immutable
class UsageAnalytics {
  const UsageAnalytics({
    this.totals = const UsageTotals(),
    this.byModel = const [],
    this.byProject = const [],
    this.recentLogs = const [],
  });

  final UsageTotals totals;
  final List<ModelUsage> byModel;
  final List<ProjectUsage> byProject;
  final List<UsageLog> recentLogs;

  bool get isEmpty => totals.callCount == 0 && byModel.isEmpty;
}
