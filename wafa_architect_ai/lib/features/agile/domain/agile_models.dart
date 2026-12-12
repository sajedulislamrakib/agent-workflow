import 'package:flutter/foundation.dart';

/// Priority of a queued feature in the sequential sprint backlog.
enum BacklogPriority { high, medium, low }

extension BacklogPriorityX on BacklogPriority {
  String get apiValue => switch (this) {
        BacklogPriority.high => 'high',
        BacklogPriority.medium => 'medium',
        BacklogPriority.low => 'low',
      };

  String get label => switch (this) {
        BacklogPriority.high => 'High',
        BacklogPriority.medium => 'Medium',
        BacklogPriority.low => 'Low',
      };
}

BacklogPriority backlogPriorityFromString(String? raw) {
  switch ((raw ?? '').toLowerCase()) {
    case 'high':
      return BacklogPriority.high;
    case 'low':
      return BacklogPriority.low;
    default:
      return BacklogPriority.medium;
  }
}

/// Lifecycle status of a backlog item.
enum BacklogStatus { queued, inProgress, completed, failed }

extension BacklogStatusX on BacklogStatus {
  String get apiValue => switch (this) {
        BacklogStatus.queued => 'queued',
        BacklogStatus.inProgress => 'in_progress',
        BacklogStatus.completed => 'completed',
        BacklogStatus.failed => 'failed',
      };

  String get label => switch (this) {
        BacklogStatus.queued => 'Queued',
        BacklogStatus.inProgress => 'In Progress',
        BacklogStatus.completed => 'Completed',
        BacklogStatus.failed => 'Failed',
      };

  bool get isActive => this == BacklogStatus.inProgress;
  bool get isQueued => this == BacklogStatus.queued;
  bool get isTerminal =>
      this == BacklogStatus.completed || this == BacklogStatus.failed;
}

BacklogStatus backlogStatusFromString(String? raw) {
  switch ((raw ?? '').toLowerCase()) {
    case 'in_progress':
    case 'inprogress':
    case 'running':
      return BacklogStatus.inProgress;
    case 'completed':
    case 'done':
      return BacklogStatus.completed;
    case 'failed':
    case 'error':
      return BacklogStatus.failed;
    default:
      return BacklogStatus.queued;
  }
}

/// Execution mode for a queued feature.
enum BacklogExecutionMode { sdlc, parallelTeam }

extension BacklogExecutionModeX on BacklogExecutionMode {
  String get apiValue => switch (this) {
        BacklogExecutionMode.sdlc => 'sdlc',
        BacklogExecutionMode.parallelTeam => 'parallel-team',
      };

  String get label => switch (this) {
        BacklogExecutionMode.sdlc => 'Full SDLC',
        BacklogExecutionMode.parallelTeam => 'Fast Team',
      };
}

BacklogExecutionMode backlogModeFromString(String? raw) {
  switch ((raw ?? '').toLowerCase()) {
    case 'parallel-team':
    case 'parallel_team':
    case 'parallelteam':
    case 'parallel':
    case 'team':
      return BacklogExecutionMode.parallelTeam;
    default:
      return BacklogExecutionMode.sdlc;
  }
}

/// A single queued feature/story in a project's sequential sprint queue.
@immutable
class BacklogItem {
  const BacklogItem({
    required this.id,
    required this.projectPath,
    required this.title,
    required this.requirements,
    required this.priority,
    required this.status,
    required this.executionMode,
    this.summary = '',
    this.createdAt,
    this.startedAt,
    this.completedAt,
  });

  final String id;
  final String projectPath;
  final String title;
  final String requirements;
  final BacklogPriority priority;
  final BacklogStatus status;
  final BacklogExecutionMode executionMode;
  final String summary;
  final String? createdAt;
  final String? startedAt;
  final String? completedAt;

  BacklogItem copyWith({
    String? id,
    String? projectPath,
    String? title,
    String? requirements,
    BacklogPriority? priority,
    BacklogStatus? status,
    BacklogExecutionMode? executionMode,
    String? summary,
    String? createdAt,
    String? startedAt,
    String? completedAt,
  }) {
    return BacklogItem(
      id: id ?? this.id,
      projectPath: projectPath ?? this.projectPath,
      title: title ?? this.title,
      requirements: requirements ?? this.requirements,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      executionMode: executionMode ?? this.executionMode,
      summary: summary ?? this.summary,
      createdAt: createdAt ?? this.createdAt,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }
}

/// Result of `POST /api/agile/backlog`.
@immutable
class EnqueuedBacklogItem {
  const EnqueuedBacklogItem({
    required this.item,
    required this.queuePosition,
    required this.workerActive,
  });

  final BacklogItem item;
  final int queuePosition;
  final bool workerActive;
}
