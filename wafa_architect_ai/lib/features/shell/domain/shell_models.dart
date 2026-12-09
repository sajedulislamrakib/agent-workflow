import 'package:flutter/foundation.dart';

import '../../../core/constants/layout_limits.dart';

enum ExplorerViewMode { split, tree, code }

@immutable
class PersistedLayout {
  const PersistedLayout({
    this.leftWidth = LayoutLimits.leftDefault,
    this.rightWidth = LayoutLimits.rightDefault,
    this.leftOpen = true,
    this.rightOpen = true,
    this.rightSplitRatio = LayoutLimits.splitDefault,
    this.rightViewMode = ExplorerViewMode.split,
  });

  final double leftWidth;
  final double rightWidth;
  final bool leftOpen;
  final bool rightOpen;
  final double rightSplitRatio;
  final ExplorerViewMode rightViewMode;

  PersistedLayout copyWith({
    double? leftWidth,
    double? rightWidth,
    bool? leftOpen,
    bool? rightOpen,
    double? rightSplitRatio,
    ExplorerViewMode? rightViewMode,
  }) {
    return PersistedLayout(
      leftWidth: (leftWidth ?? this.leftWidth)
          .clamp(LayoutLimits.leftMin, LayoutLimits.leftMax),
      rightWidth: (rightWidth ?? this.rightWidth)
          .clamp(LayoutLimits.rightMin, LayoutLimits.rightMax),
      leftOpen: leftOpen ?? this.leftOpen,
      rightOpen: rightOpen ?? this.rightOpen,
      rightSplitRatio: (rightSplitRatio ?? this.rightSplitRatio)
          .clamp(LayoutLimits.splitMin, LayoutLimits.splitMax),
      rightViewMode: rightViewMode ?? this.rightViewMode,
    );
  }

  Map<String, dynamic> toJson() => {
        'leftWidth': leftWidth,
        'rightWidth': rightWidth,
        'leftOpen': leftOpen,
        'rightOpen': rightOpen,
        'rightSplitRatio': rightSplitRatio,
        'rightViewMode': rightViewMode.name,
      };

  factory PersistedLayout.fromJson(Map<String, dynamic> json) {
    final modeName = json['rightViewMode'] as String?;
    final mode = ExplorerViewMode.values.firstWhere(
      (e) => e.name == modeName,
      orElse: () => ExplorerViewMode.split,
    );

    return const PersistedLayout().copyWith(
      leftWidth: (json['leftWidth'] as num?)?.toDouble(),
      rightWidth: (json['rightWidth'] as num?)?.toDouble(),
      leftOpen: json['leftOpen'] as bool?,
      rightOpen: json['rightOpen'] as bool?,
      rightSplitRatio: (json['rightSplitRatio'] as num?)?.toDouble(),
      rightViewMode: mode,
    );
  }
}

@immutable
class ModelContextConfig {
  const ModelContextConfig({
    this.model = 'Gemini 2.5 Pro',
    this.stack = 'Flutter + Supabase',
    this.endpoint = 'localhost:3333',
  });

  final String model;
  final String stack;
  final String endpoint;

  ModelContextConfig copyWith({
    String? model,
    String? stack,
    String? endpoint,
  }) {
    return ModelContextConfig(
      model: model ?? this.model,
      stack: stack ?? this.stack,
      endpoint: endpoint ?? this.endpoint,
    );
  }
}

const List<String> kModelOptions = [
  'Gemini 2.5 Pro',
  'Gemini 2.5 Flash',
  'Claude 3.7 Sonnet (Local Proxy)',
  'Qwen 2.5 Coder 32B (Ollama)',
];

const List<String> kStackOptions = [
  'Flutter + Supabase',
  'Flutter + Riverpod',
  'Next.js + Postgres',
  'Node.js + LangGraph',
];
