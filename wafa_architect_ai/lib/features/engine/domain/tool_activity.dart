import 'package:flutter/foundation.dart';

enum ToolKind { rag, web, read, write, shell }

enum ToolStatus { queued, running, done, failed }

@immutable
class ToolActivity {
  const ToolActivity({
    required this.id,
    required this.kind,
    required this.label,
    required this.status,
    this.durationLabel,
    this.filePath,
    this.workspaceId,
    this.errorDetails,
  });

  final String id;
  final ToolKind kind;
  final String label;
  final ToolStatus status;
  final String? durationLabel;
  final String? filePath;
  final String? workspaceId;
  final String? errorDetails;

  ToolActivity copyWith({
    String? id,
    ToolKind? kind,
    String? label,
    ToolStatus? status,
    String? durationLabel,
    String? filePath,
    String? workspaceId,
    String? errorDetails,
  }) {
    return ToolActivity(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      label: label ?? this.label,
      status: status ?? this.status,
      durationLabel: durationLabel ?? this.durationLabel,
      filePath: filePath ?? this.filePath,
      workspaceId: workspaceId ?? this.workspaceId,
      errorDetails: errorDetails ?? this.errorDetails,
    );
  }
}
