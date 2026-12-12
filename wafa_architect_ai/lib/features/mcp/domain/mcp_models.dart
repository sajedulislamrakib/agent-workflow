import 'package:flutter/foundation.dart';

/// Transport used to talk to an MCP server.
enum McpTransport { stdio, http, sse }

extension McpTransportX on McpTransport {
  String get apiValue => name;

  String get label => switch (this) {
        McpTransport.stdio => 'stdio (Local CLI)',
        McpTransport.http => 'Streamable HTTP',
        McpTransport.sse => 'SSE (Remote)',
      };

  bool get isRemote => this != McpTransport.stdio;
}

McpTransport mcpTransportFromString(String? raw) {
  switch ((raw ?? '').toLowerCase()) {
    case 'http':
      return McpTransport.http;
    case 'sse':
      return McpTransport.sse;
    default:
      return McpTransport.stdio;
  }
}

/// When an MCP server should be activated for a project.
enum McpActivationMode { autoStack, always, manual }

extension McpActivationModeX on McpActivationMode {
  String get apiValue => switch (this) {
        McpActivationMode.autoStack => 'auto-stack',
        McpActivationMode.always => 'always',
        McpActivationMode.manual => 'manual',
      };

  String get label => switch (this) {
        McpActivationMode.autoStack => 'Auto-Stack',
        McpActivationMode.always => 'Always',
        McpActivationMode.manual => 'Manual',
      };
}

McpActivationMode mcpActivationFromString(String? raw) {
  switch ((raw ?? '').toLowerCase()) {
    case 'auto-stack':
    case 'autostack':
    case 'auto':
      return McpActivationMode.autoStack;
    case 'always':
      return McpActivationMode.always;
    default:
      return McpActivationMode.manual;
  }
}

/// A configured MCP server registered in the dynamic registry.
@immutable
class McpServer {
  const McpServer({
    required this.id,
    required this.label,
    required this.transport,
    required this.activationMode,
    this.targetStacks = const ['all'],
    this.enabled = true,
    this.matchedForProject = false,
    this.command,
    this.args = const [],
    this.env = const {},
    this.url,
    this.headers = const {},
  });

  final String id;
  final String label;
  final McpTransport transport;
  final McpActivationMode activationMode;
  final List<String> targetStacks;
  final bool enabled;
  final bool matchedForProject;
  final String? command;
  final List<String> args;
  final Map<String, String> env;
  final String? url;
  final Map<String, String> headers;

  /// Compact endpoint preview (command run or remote URL).
  String get endpointPreview => switch (transport) {
        McpTransport.stdio =>
          [command ?? '', ...args].where((s) => s.isNotEmpty).join(' '),
        McpTransport.http || McpTransport.sse => url ?? '',
      };

  McpServer copyWith({
    String? id,
    String? label,
    McpTransport? transport,
    McpActivationMode? activationMode,
    List<String>? targetStacks,
    bool? enabled,
    bool? matchedForProject,
    String? command,
    List<String>? args,
    Map<String, String>? env,
    String? url,
    Map<String, String>? headers,
  }) {
    return McpServer(
      id: id ?? this.id,
      label: label ?? this.label,
      transport: transport ?? this.transport,
      activationMode: activationMode ?? this.activationMode,
      targetStacks: targetStacks ?? this.targetStacks,
      enabled: enabled ?? this.enabled,
      matchedForProject: matchedForProject ?? this.matchedForProject,
      command: command ?? this.command,
      args: args ?? this.args,
      env: env ?? this.env,
      url: url ?? this.url,
      headers: headers ?? this.headers,
    );
  }
}

/// Result of `GET /api/mcp/servers?root=...`.
@immutable
class McpServerCatalog {
  const McpServerCatalog({
    this.servers = const [],
    this.presets = const [],
    this.detectedProjectStacks = const [],
  });

  final List<McpServer> servers;
  final List<String> presets;
  final List<String> detectedProjectStacks;
}

/// Result of `POST /api/mcp/servers/:id/test`.
@immutable
class McpTestResult {
  const McpTestResult({
    required this.ok,
    required this.serverId,
    required this.transport,
    required this.toolsCount,
    this.tools = const [],
  });

  final bool ok;
  final String serverId;
  final McpTransport transport;
  final int toolsCount;
  final List<String> tools;
}

/// Editable draft for the "+ Add MCP Server" form.
@immutable
class McpServerDraft {
  const McpServerDraft({
    required this.id,
    required this.label,
    required this.transport,
    required this.activationMode,
    this.targetStacks = const ['all'],
    this.enabled = true,
    this.command,
    this.args = const [],
    this.env = const {},
    this.url,
    this.headers = const {},
  });

  final String id;
  final String label;
  final McpTransport transport;
  final McpActivationMode activationMode;
  final List<String> targetStacks;
  final bool enabled;
  final String? command;
  final List<String> args;
  final Map<String, String> env;
  final String? url;
  final Map<String, String> headers;
}

/// 24/7 low-cost budget guard & fallback chain configuration.
@immutable
class BudgetConfig {
  const BudgetConfig({
    this.dailyBudgetUsd = 1.5,
    this.monthlyBudgetUsd = 25.0,
    this.slidingWindowMessages = 14,
    this.autoDowngradeOnBudget = true,
    this.fallbackOrder = kBudgetFallbackOrderSeed,
  });

  final double dailyBudgetUsd;
  final double monthlyBudgetUsd;
  final int slidingWindowMessages;
  final bool autoDowngradeOnBudget;
  final List<String> fallbackOrder;

  BudgetConfig copyWith({
    double? dailyBudgetUsd,
    double? monthlyBudgetUsd,
    int? slidingWindowMessages,
    bool? autoDowngradeOnBudget,
    List<String>? fallbackOrder,
  }) {
    return BudgetConfig(
      dailyBudgetUsd: dailyBudgetUsd ?? this.dailyBudgetUsd,
      monthlyBudgetUsd: monthlyBudgetUsd ?? this.monthlyBudgetUsd,
      slidingWindowMessages:
          slidingWindowMessages ?? this.slidingWindowMessages,
      autoDowngradeOnBudget:
          autoDowngradeOnBudget ?? this.autoDowngradeOnBudget,
      fallbackOrder: fallbackOrder ?? this.fallbackOrder,
    );
  }
}

/// Default fallback chain (matches `docs/BACKEND_API_SPEC.md`).
const List<String> kBudgetFallbackOrderSeed = [
  'gemini-fast',
  'groq-fast',
  'openrouter-coder',
  'local-ollama',
];

