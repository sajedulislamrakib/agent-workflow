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
    this.model = 'Local Ollama (qwen2.5-coder:7b)',
    this.modelId = kDefaultModelId,
    this.stack = 'Flutter + Supabase',
    this.endpoint = 'localhost:3333',
    this.fastMode = false,
  });

  final String model;
  final String modelId;
  final String stack;
  final String endpoint;
  final bool fastMode;

  ModelContextConfig copyWith({
    String? model,
    String? modelId,
    String? stack,
    String? endpoint,
    bool? fastMode,
  }) {
    return ModelContextConfig(
      model: model ?? this.model,
      modelId: modelId ?? this.modelId,
      stack: stack ?? this.stack,
      endpoint: endpoint ?? this.endpoint,
      fastMode: fastMode ?? this.fastMode,
    );
  }
}

/// A selectable model router preset. `id` is transmitted as `modelId`.
@immutable
class ModelPreset {
  const ModelPreset({required this.id, required this.label, this.tier});

  final String id;
  final String label;
  final String? tier;
}

/// Local-first default: Ollama `qwen2.5-coder:7b`, then Gemini 3.8 Flash tiers.
const String kDefaultModelId = 'local-ollama';

const List<ModelPreset> kModelCatalog = [
  ModelPreset(
    id: 'local-ollama',
    label: 'Local Ollama (qwen2.5-coder:7b)',
    tier: 'coding',
  ),
  ModelPreset(id: 'gemini-fast', label: 'Gemini 3.8 Flash (Fast)', tier: 'fast'),
  ModelPreset(
    id: 'gemini-coding',
    label: 'Gemini 3.8 Flash (Coding)',
    tier: 'coding',
  ),
  ModelPreset(
    id: 'gemini-architect',
    label: 'Gemini 3.8 Flash (Architect)',
    tier: 'architect',
  ),
  ModelPreset(
    id: 'openrouter-coder',
    label: 'OpenRouter Claude Sonnet 4',
    tier: 'coding',
  ),
  ModelPreset(id: 'groq-fast', label: 'Groq (Fast)', tier: 'fast'),
];

ModelPreset modelPresetForId(String id) {
  for (final preset in kModelCatalog) {
    if (preset.id == id) return preset;
  }
  return kModelCatalog.first;
}

const List<String> kStackOptions = [
  'Flutter + Supabase',
  'Flutter + Riverpod',
  'Next.js + Postgres',
  'Node.js + LangGraph',
];
