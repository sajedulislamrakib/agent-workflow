import 'package:flutter/foundation.dart';

import '../../engine/domain/tool_activity.dart';

enum BlueprintStatus {
  draft('Draft'),
  awaitingApproval('Awaiting approval'),
  building('Building'),
  done('Done');

  const BlueprintStatus(this.label);
  final String label;
}

enum PhaseStatus { pending, running, done }

@immutable
class BlueprintPhaseItem {
  const BlueprintPhaseItem({
    required this.id,
    required this.label,
    required this.done,
  });

  final String id;
  final String label;
  final bool done;

  BlueprintPhaseItem copyWith({String? id, String? label, bool? done}) {
    return BlueprintPhaseItem(
      id: id ?? this.id,
      label: label ?? this.label,
      done: done ?? this.done,
    );
  }
}

@immutable
class BlueprintPhase {
  const BlueprintPhase({
    required this.id,
    required this.number,
    required this.title,
    required this.fileCount,
    required this.status,
    required this.items,
  });

  final String id;
  final int number;
  final String title;
  final int fileCount;
  final PhaseStatus status;
  final List<BlueprintPhaseItem> items;

  BlueprintPhase copyWith({
    String? id,
    int? number,
    String? title,
    int? fileCount,
    PhaseStatus? status,
    List<BlueprintPhaseItem>? items,
  }) {
    return BlueprintPhase(
      id: id ?? this.id,
      number: number ?? this.number,
      title: title ?? this.title,
      fileCount: fileCount ?? this.fileCount,
      status: status ?? this.status,
      items: items ?? this.items,
    );
  }
}

@immutable
class BlueprintData {
  const BlueprintData({
    required this.id,
    required this.projectName,
    required this.summary,
    required this.stack,
    required this.status,
    required this.phases,
    this.revisionNote,
  });

  final String id;
  final String projectName;
  final String summary;
  final List<String> stack;
  final BlueprintStatus status;
  final List<BlueprintPhase> phases;
  final String? revisionNote;

  BlueprintData copyWith({
    String? id,
    String? projectName,
    String? summary,
    List<String>? stack,
    BlueprintStatus? status,
    List<BlueprintPhase>? phases,
    String? revisionNote,
  }) {
    return BlueprintData(
      id: id ?? this.id,
      projectName: projectName ?? this.projectName,
      summary: summary ?? this.summary,
      stack: stack ?? this.stack,
      status: status ?? this.status,
      phases: phases ?? this.phases,
      revisionNote: revisionNote ?? this.revisionNote,
    );
  }
}

enum ChatRole { user, assistant }

@immutable
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.timestamp,
    this.activities = const [],
    this.activitySummary,
    this.activitiesExpandedDefault = false,
    this.blueprint,
    this.isStreaming = false,
    this.attachedContext = const [],
  });

  final String id;
  final ChatRole role;
  final String content;
  final String timestamp;
  final List<ToolActivity> activities;
  final String? activitySummary;
  final bool activitiesExpandedDefault;
  final BlueprintData? blueprint;
  final bool isStreaming;
  final List<String> attachedContext;

  ChatMessage copyWith({
    String? id,
    ChatRole? role,
    String? content,
    String? timestamp,
    List<ToolActivity>? activities,
    String? activitySummary,
    bool? activitiesExpandedDefault,
    BlueprintData? blueprint,
    bool? isStreaming,
    List<String>? attachedContext,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      role: role ?? this.role,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
      activities: activities ?? this.activities,
      activitySummary: activitySummary ?? this.activitySummary,
      activitiesExpandedDefault:
          activitiesExpandedDefault ?? this.activitiesExpandedDefault,
      blueprint: blueprint ?? this.blueprint,
      isStreaming: isStreaming ?? this.isStreaming,
      attachedContext: attachedContext ?? this.attachedContext,
    );
  }
}
