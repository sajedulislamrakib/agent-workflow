import 'package:flutter/foundation.dart';

/// Lifecycle status of an autonomous execution plan.
enum PlanStatus { awaitingApproval, running, completed, failed, rejected }

extension PlanStatusX on PlanStatus {
  String get apiValue => switch (this) {
        PlanStatus.awaitingApproval => 'awaiting_approval',
        PlanStatus.running => 'running',
        PlanStatus.completed => 'completed',
        PlanStatus.failed => 'failed',
        PlanStatus.rejected => 'rejected',
      };

  String get label => switch (this) {
        PlanStatus.awaitingApproval => 'Awaiting approval',
        PlanStatus.running => 'Running',
        PlanStatus.completed => 'Completed',
        PlanStatus.failed => 'Failed',
        PlanStatus.rejected => 'Rejected',
      };

  bool get isAwaitingApproval => this == PlanStatus.awaitingApproval;
  bool get isTerminal =>
      this == PlanStatus.completed ||
      this == PlanStatus.failed ||
      this == PlanStatus.rejected;
}

PlanStatus planStatusFromString(String? raw) {
  switch ((raw ?? '').toLowerCase()) {
    case 'running':
      return PlanStatus.running;
    case 'completed':
    case 'done':
      return PlanStatus.completed;
    case 'failed':
    case 'error':
      return PlanStatus.failed;
    case 'rejected':
      return PlanStatus.rejected;
    default:
      return PlanStatus.awaitingApproval;
  }
}

/// A single task inside an execution-plan wave.
@immutable
class PlanTask {
  const PlanTask({
    required this.id,
    required this.role,
    required this.title,
    this.instructions = '',
    this.dependsOn = const [],
    this.handoffContract = '',
  });

  final String id;
  final String role;
  final String title;
  final String instructions;
  final List<String> dependsOn;
  final String handoffContract;
}

/// A wave of (optionally parallel) tasks inside an execution plan.
@immutable
class PlanWave {
  const PlanWave({
    required this.wave,
    this.parallel = true,
    this.tasks = const [],
  });

  final int wave;
  final bool parallel;
  final List<PlanTask> tasks;
}

/// A multi-wave autonomous execution blueprint from `/api/orchestrator/*`.
@immutable
class ExecutionPlan {
  const ExecutionPlan({
    required this.planId,
    required this.status,
    required this.projectPath,
    required this.goal,
    this.analysis = '',
    this.architectureBlueprint = '',
    this.waves = const [],
    this.estimatedCostUsd,
  });

  final String planId;
  final PlanStatus status;
  final String projectPath;
  final String goal;
  final String analysis;
  final String architectureBlueprint;
  final List<PlanWave> waves;
  final double? estimatedCostUsd;

  int get totalTasks =>
      waves.fold(0, (sum, wave) => sum + wave.tasks.length);

  ExecutionPlan copyWith({
    String? planId,
    PlanStatus? status,
    String? projectPath,
    String? goal,
    String? analysis,
    String? architectureBlueprint,
    List<PlanWave>? waves,
    double? estimatedCostUsd,
  }) {
    return ExecutionPlan(
      planId: planId ?? this.planId,
      status: status ?? this.status,
      projectPath: projectPath ?? this.projectPath,
      goal: goal ?? this.goal,
      analysis: analysis ?? this.analysis,
      architectureBlueprint: architectureBlueprint ?? this.architectureBlueprint,
      waves: waves ?? this.waves,
      estimatedCostUsd: estimatedCostUsd ?? this.estimatedCostUsd,
    );
  }
}

/// A pending human-in-the-loop approval gate (`GET /api/approvals/pending`).
@immutable
class ApprovalItem {
  const ApprovalItem({
    required this.id,
    required this.actionType,
    required this.target,
    required this.reason,
    this.createdAt,
  });

  final String id;
  final String actionType;
  final String target;
  final String reason;
  final String? createdAt;

  String get actionLabel => switch (actionType) {
        'delete_item' => 'Delete',
        'risky_command' => 'Risky command',
        _ => actionType.isEmpty ? 'Action' : actionType,
      };
}
