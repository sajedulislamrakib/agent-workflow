import 'package:flutter/foundation.dart';

/// One slash command from `GET /api/commands` (spec §2.8).
@immutable
class SlashCommandItem {
  const SlashCommandItem({
    required this.command,
    required this.role,
    required this.label,
    required this.description,
    required this.preferredTier,
  });

  /// e.g. `/plan`, `/debug`.
  final String command;
  final String role;
  final String label;
  final String description;
  final String preferredTier;

  /// Composer mode derived from this command (single source of truth:
  /// `/plan` → plan, `/debug` → debug, `/fast`/`/ask` → ask, else code).
  ComposerMode get mode => switch (command.toLowerCase()) {
    '/plan' => ComposerMode.plan,
    '/debug' => ComposerMode.debug,
    '/fast' || '/ask' => ComposerMode.ask,
    _ => ComposerMode.code,
  };
}

/// Bundled fallback mirroring the 10 live commands (spec §2.8), used when
/// the engine is offline so the `/` palette never renders empty.
const List<SlashCommandItem> kBundledSlashCommands = [
  SlashCommandItem(
    command: '/plan',
    role: 'autonomous-orchestrator',
    label: 'Autonomous Plan & Orchestrate',
    description:
        'Analyze project, generate a multi-wave specialist execution blueprint',
    preferredTier: 'architect',
  ),
  SlashCommandItem(
    command: '/analysis',
    role: 'requirements',
    label: 'Project Analysis',
    description: 'Scan the active project and summarize stacks, risks, gaps',
    preferredTier: 'architect',
  ),
  SlashCommandItem(
    command: '/architect',
    role: 'architect',
    label: 'Architecture Review',
    description: 'Principal-architect design review of the active project',
    preferredTier: 'architect',
  ),
  SlashCommandItem(
    command: '/implement',
    role: 'parallel-coding',
    label: 'Parallel Implement',
    description: 'Dispatch backend + frontend specialists in parallel',
    preferredTier: 'coding',
  ),
  SlashCommandItem(
    command: '/qa',
    role: 'qa',
    label: 'QA & Verification',
    description: 'Run checks, golden QA, and verification passes',
    preferredTier: 'coding',
  ),
  SlashCommandItem(
    command: '/debug',
    role: 'debugger',
    label: 'Debug',
    description: 'Root-cause debugging of errors and failing behavior',
    preferredTier: 'coding',
  ),
  SlashCommandItem(
    command: '/docs',
    role: 'docs',
    label: 'Documentation',
    description: 'Generate or update project documentation',
    preferredTier: 'fast',
  ),
  SlashCommandItem(
    command: '/devops',
    role: 'devops',
    label: 'DevOps & Release',
    description: 'CI, release preparation, and pipeline tasks',
    preferredTier: 'coding',
  ),
  SlashCommandItem(
    command: '/sdlc',
    role: 'full-sdlc',
    label: 'Full SDLC Pipeline',
    description: 'Run the 5-stage end-to-end SDLC pipeline job',
    preferredTier: 'architect',
  ),
  SlashCommandItem(
    command: '/queue',
    role: 'agile-queue',
    label: 'Sprint Queue',
    description: 'Enqueue work into the per-project agile backlog',
    preferredTier: 'coding',
  ),
];

/// Composer mode (Kilo menu). Derived from the selected slash command —
/// never stored separately, so bar reflection and sent payload agree.
enum ComposerMode {
  code('Code'),
  plan('Plan'),
  ask('Ask'),
  debug('Debug');

  const ComposerMode(this.label);
  final String label;

  /// Command prefix written into the prompt for this mode (`''` for Code).
  String get commandPrefix => switch (this) {
    ComposerMode.code => '',
    ComposerMode.plan => '/plan ',
    ComposerMode.ask => '/ask ',
    ComposerMode.debug => '/debug ',
  };

  /// Ask = instant direct streaming path (`fastMode`, spec §2.3).
  bool get isFast => this == ComposerMode.ask;
}

/// A prompt parked in the composer's single-draft queue slot while a
/// stream is running; drained exactly once when streaming ends.
@immutable
class QueuedComposerPrompt {
  const QueuedComposerPrompt({required this.prompt, required this.mentions});

  final String prompt;
  final List<String> mentions;
}
