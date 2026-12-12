import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../features/engine/domain/tool_activity.dart';
import '../network/api_endpoints.dart';

/// Declarative registry mapping engine tool ids to contextual badge icons.
///
/// Adding a dedicated visual for a new tool is a single map entry here — no
/// edits to the badge widget or any exhaustive switch (Open/Closed Principle).
abstract final class ToolVisuals {
  const ToolVisuals._();

  static const Map<String, IconData> _toolIcons = {
    ApiEndpoints.toolManageGitWorktree: LucideIcons.gitFork,
    ApiEndpoints.toolEnqueueAgileStory: LucideIcons.listChecks,
    ApiEndpoints.toolMcpHubBridge: LucideIcons.graphHub,
    ApiEndpoints.toolAutonomousPlan: LucideIcons.network,
    ApiEndpoints.toolFlutterMcpBridge: LucideIcons.smartphone,
    ApiEndpoints.toolFlutterDevtoolsAudit: LucideIcons.searchCheck,
    ApiEndpoints.toolScaffoldDomainBlueprint: LucideIcons.blocks,
    ApiEndpoints.toolConfigureNativePermissions: LucideIcons.shieldCheck,
    ApiEndpoints.toolGitCreateCheckpoint: LucideIcons.gitCommit,
    ApiEndpoints.toolGitRollbackCheckpoint: LucideIcons.undo2,
    ApiEndpoints.toolGitInspectDiff: LucideIcons.gitCompare,
  };

  /// Contextual icon for [activity], falling back to its [ToolKind] icon.
  static IconData iconFor(ToolActivity activity) =>
      _toolIcons[activity.id] ?? kindIcon(activity.kind);

  /// Generic icon for a tool kind.
  static IconData kindIcon(ToolKind kind) => switch (kind) {
    ToolKind.rag => LucideIcons.search,
    ToolKind.web => LucideIcons.globe,
    ToolKind.shell => LucideIcons.terminal,
    ToolKind.read || ToolKind.write => LucideIcons.fileCode2,
  };

  /// Read-only access to the registered tool-id icon overrides.
  static Map<String, IconData> get registered => Map.unmodifiable(_toolIcons);
}
