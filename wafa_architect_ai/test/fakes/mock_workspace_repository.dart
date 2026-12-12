import 'package:wafa_architect_ai/features/workspace/domain/workspace_models.dart';
import 'package:wafa_architect_ai/features/workspace/domain/workspace_repository.dart';

/// Fallback in-memory repository matching the web prototype's sample workspaces
/// when no local `~/workspaces` folder is present on disk yet.
class MockWorkspaceRepository implements WorkspaceRepository {
  const MockWorkspaceRepository();

  @override
  Future<List<WorkspaceProject>> loadWorkspaces() async {
    return buildMockWorkspaces();
  }

  @override
  Future<String?> readFileContent(
    WorkspaceProject workspace,
    String filePath,
  ) async {
    return WorkspaceTreeUtils.findFileByPath(workspace.files, filePath)?.content;
  }

  @override
  Stream<void> watchChanges() => const Stream<void>.empty();
}

List<WorkspaceProject> buildMockWorkspaces() {
  return const [
    WorkspaceProject(
      id: 'ws-wafa-architect',
      name: 'wafa_architect_ai',
      rootPath: '~/workspaces/wafa_architect_ai',
      stack: ['Flutter', 'Dart'],
      description: 'Native macOS Flutter desktop client for Wafa Architect AI',
      files: [
        FileNode(
          id: 'folder:lib',
          name: 'lib',
          path: 'lib',
          type: FileNodeType.folder,
          children: [
            FileNode(
              id: 'folder:lib/core',
              name: 'core',
              path: 'lib/core',
              type: FileNodeType.folder,
              children: [
                FileNode(
                  id: 'folder:lib/core/theme',
                  name: 'theme',
                  path: 'lib/core/theme',
                  type: FileNodeType.folder,
                  children: [
                    FileNode(
                      id: 'file:lib/core/theme/wafa_colors.dart',
                      name: 'wafa_colors.dart',
                      path: 'lib/core/theme/wafa_colors.dart',
                      type: FileNodeType.file,
                      language: 'dart',
                      statusFlag: FileStatusFlag.added,
                      content: _kWafaColorsSample,
                    ),
                    FileNode(
                      id: 'file:lib/core/theme/wafa_theme.dart',
                      name: 'wafa_theme.dart',
                      path: 'lib/core/theme/wafa_theme.dart',
                      type: FileNodeType.file,
                      language: 'dart',
                      statusFlag: FileStatusFlag.modified,
                      content: _kWafaThemeLongSample,
                    ),
                  ],
                ),
              ],
            ),
            FileNode(
              id: 'folder:lib/features',
              name: 'features',
              path: 'lib/features',
              type: FileNodeType.folder,
              children: [
                FileNode(
                  id: 'folder:lib/features/engine',
                  name: 'engine',
                  path: 'lib/features/engine',
                  type: FileNodeType.folder,
                  children: [
                    FileNode(
                      id: 'folder:lib/features/engine/domain',
                      name: 'domain',
                      path: 'lib/features/engine/domain',
                      type: FileNodeType.folder,
                      children: [
                        FileNode(
                          id: 'file:lib/features/engine/domain/agent_event.dart',
                          name: 'agent_event.dart',
                          path: 'lib/features/engine/domain/agent_event.dart',
                          type: FileNodeType.file,
                          language: 'dart',
                          statusFlag: FileStatusFlag.added,
                          content: _kAgentEventSample,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            FileNode(
              id: 'file:lib/main.dart',
              name: 'main.dart',
              path: 'lib/main.dart',
              type: FileNodeType.file,
              language: 'dart',
              content: _kMainSample,
            ),
          ],
        ),
        FileNode(
          id: 'file:pubspec.yaml',
          name: 'pubspec.yaml',
          path: 'pubspec.yaml',
          type: FileNodeType.file,
          language: 'yaml',
          content: _kPubspecSample,
        ),
      ],
    ),
    WorkspaceProject(
      id: 'ws-pulse-health',
      name: 'pulse_health_supabase',
      rootPath: '~/workspaces/pulse_health_supabase',
      stack: ['Flutter', 'Supabase'],
      description: 'Offline-first biometric sync app with Supabase RLS & Riverpod',
      files: [
        FileNode(
          id: 'folder:supabase',
          name: 'supabase',
          path: 'supabase',
          type: FileNodeType.folder,
          children: [
            FileNode(
              id: 'folder:supabase/migrations',
              name: 'migrations',
              path: 'supabase/migrations',
              type: FileNodeType.folder,
              children: [
                FileNode(
                  id: 'file:supabase/migrations/001_vitals_rls.sql',
                  name: '001_vitals_rls.sql',
                  path: 'supabase/migrations/001_vitals_rls.sql',
                  type: FileNodeType.file,
                  language: 'sql',
                  statusFlag: FileStatusFlag.added,
                  content: _kVitalsSqlSample,
                ),
              ],
            ),
          ],
        ),
        FileNode(
          id: 'folder:lib-pulse',
          name: 'lib',
          path: 'lib',
          type: FileNodeType.folder,
          children: [
            FileNode(
              id: 'file:lib/sync_engine.dart',
              name: 'sync_engine.dart',
              path: 'lib/sync_engine.dart',
              type: FileNodeType.file,
              language: 'dart',
              content: _kSyncEngineSample,
            ),
          ],
        ),
      ],
    ),
    WorkspaceProject(
      id: 'ws-langgraph-engine',
      name: 'wafa_local_engine',
      rootPath: '~/workspaces/wafa_local_engine',
      stack: ['Node.js'],
      description: 'Local Express + LangGraph SSE orchestrator on localhost:3333',
      files: [
        FileNode(
          id: 'folder:src',
          name: 'src',
          path: 'src',
          type: FileNodeType.folder,
          children: [
            FileNode(
              id: 'file:src/server.ts',
              name: 'server.ts',
              path: 'src/server.ts',
              type: FileNodeType.file,
              language: 'typescript',
              content: _kServerTsSample,
            ),
          ],
        ),
      ],
    ),
  ];
}

const String _kWafaColorsSample = '''import 'package:flutter/material.dart';

@immutable
class WafaColors extends ThemeExtension<WafaColors> {
  const WafaColors({
    required this.bgBase,
    required this.bgSurface,
    required this.bgElevated,
    required this.bgHover,
    required this.bgSelected,
    required this.borderSubtle,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accentSky,
    required this.accentAmber,
    required this.statusSuccess,
    required this.statusError,
  });

  final Color bgBase;
  final Color bgSurface;
  final Color bgElevated;
  final Color bgHover;
  final Color bgSelected;
  final Color borderSubtle;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accentSky;
  final Color accentAmber;
  final Color statusSuccess;
  final Color statusError;

  static const WafaColors dark = WafaColors(
    bgBase: Color(0xFF121418),
    bgSurface: Color(0xFF181B20),
    bgElevated: Color(0xFF1E222A),
    bgHover: Color(0xFF232833),
    bgSelected: Color(0xFF28303D),
    borderSubtle: Color(0xFF252A34),
    borderStrong: Color(0xFF343B48),
    textPrimary: Color(0xFFE4E1D8),
    textSecondary: Color(0xFFA8A59B),
    textMuted: Color(0xFF6F7480),
    accentSky: Color(0xFF7CB4E6),
    accentAmber: Color(0xFFE3B766),
    statusSuccess: Color(0xFF8DBE9B),
    statusError: Color(0xFFD98B80),
  );
}
''';

const String _kWafaThemeLongSample = '''import 'dart:ui';
import 'package:flutter/material.dart';
import 'wafa_colors.dart';

/// Spacing (4pt grid), corner radii, motion timings, and overlay elevation tokens.
@immutable
class WafaMetrics extends ThemeExtension<WafaMetrics> {
  const WafaMetrics({
    this.sp4 = 4,
    this.sp8 = 8,
    this.sp12 = 12,
    this.sp16 = 16,
    this.sp20 = 20,
    this.sp24 = 24,
    this.sp32 = 32,
    this.radiusSmall = 6,
    this.radiusMedium = 10,
    this.radiusLarge = 14,
    this.titleBarHeight = 48,
    this.overlayShadow = const [
      BoxShadow(
        color: Color(0x59000000),
        blurRadius: 24,
        offset: Offset(0, 8),
      ),
    ],
  });

  final double sp4;
  final double sp8;
  final double sp12;
  final double sp16;
  final double sp20;
  final double sp24;
  final double sp32;
  final double radiusSmall;
  final double radiusMedium;
  final double radiusLarge;
  final double titleBarHeight;
  final List<BoxShadow> overlayShadow;

  @override
  WafaMetrics copyWith({
    double? radiusSmall,
    double? radiusMedium,
    double? radiusLarge,
  }) {
    return WafaMetrics(
      radiusSmall: radiusSmall ?? this.radiusSmall,
      radiusMedium: radiusMedium ?? this.radiusMedium,
      radiusLarge: radiusLarge ?? this.radiusLarge,
    );
  }

  @override
  WafaMetrics lerp(covariant ThemeExtension<WafaMetrics>? other, double t) {
    if (other is! WafaMetrics) return this;
    return WafaMetrics(
      radiusSmall: lerpDouble(radiusSmall, other.radiusSmall, t)!,
      radiusMedium: lerpDouble(radiusMedium, other.radiusMedium, t)!,
      radiusLarge: lerpDouble(radiusLarge, other.radiusLarge, t)!,
    );
  }
}

/// Complete Material 3 dark ThemeData builder for Wafa Architect AI.
ThemeData buildWafaTheme() {
  const colors = WafaColors.dark;
  const metrics = WafaMetrics();

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    fontFamily: 'Inter',
    scaffoldBackgroundColor: colors.bgBase,
    canvasColor: colors.bgSurface,
    dividerColor: colors.borderSubtle,
    colorScheme: ColorScheme.dark(
      primary: colors.accentSky,
      onPrimary: colors.bgBase,
      secondary: colors.accentAmber,
      onSecondary: colors.bgBase,
      surface: colors.bgSurface,
      onSurface: colors.textPrimary,
      error: colors.statusError,
      onError: colors.bgBase,
      outline: colors.borderSubtle,
      outlineVariant: colors.borderStrong,
    ),
    focusColor: colors.accentSky.withValues(alpha: 0.28),
    hoverColor: colors.bgHover,
    splashFactory: NoSplash.splashFactory,
    tooltipTheme: TooltipThemeData(
      waitDuration: const Duration(milliseconds: 350),
      decoration: BoxDecoration(
        color: colors.bgElevated,
        borderRadius: BorderRadius.circular(metrics.radiusSmall),
        border: Border.all(color: colors.borderStrong),
        boxShadow: metrics.overlayShadow,
      ),
    ),
    extensions: const [colors, metrics],
  );
}
''';

const String _kAgentEventSample = '''import 'package:flutter/foundation.dart';

@immutable
sealed class AgentEvent {
  const AgentEvent({required this.timestamp});
  final DateTime timestamp;
}

final class AgentThinkingEvent extends AgentEvent {
  const AgentThinkingEvent({required this.message, required super.timestamp});
  final String message;
}

final class AgentToolStartEvent extends AgentEvent {
  const AgentToolStartEvent({
    required this.toolId,
    required this.label,
    required this.kind,
    this.filePath,
    required super.timestamp,
  });

  final String toolId;
  final String label;
  final String kind;
  final String? filePath;
}

final class AgentTokenEvent extends AgentEvent {
  const AgentTokenEvent({required this.delta, required super.timestamp});
  final String delta;
}
''';

const String _kMainSample = '''import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/wafa_theme.dart';
import 'features/shell/presentation/wafa_shell_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: WafaArchitectApp()));
}

class WafaArchitectApp extends StatelessWidget {
  const WafaArchitectApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wafa Architect AI',
      debugShowCheckedModeBanner: false,
      theme: buildWafaTheme(),
      home: const WafaShellScreen(),
    );
  }
}
''';

const String _kPubspecSample = '''name: wafa_architect_ai
description: Personal AI Lead Software Engineer & macOS Desktop Workspace by Wafa Tech Lab.
publish_to: 'none'
version: 1.4.2+42

environment:
  sdk: ^3.13.2

dependencies:
  flutter:
    sdk: flutter
  flutter_riverpod: ^3.5.0
  window_manager: ^0.6.0
  flutter_markdown: ^0.7.7+1
  re_highlight: ^0.0.3
  multi_split_view: ^3.6.2
  flutter_animate: ^4.5.2
  lucide_icons_flutter: ^4.0.5
  http: ^1.6.0
  shared_preferences: ^2.5.6
''';

const String _kVitalsSqlSample = '''-- Row Level Security for personal vitals telemetry
create table if not exists public.vital_readings (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  recorded_at timestamptz not null default now(),
  heart_rate_bpm smallint check (heart_rate_bpm between 28 and 240),
  hrv_ms numeric(6,2),
  source_device text not null
);

alter table public.vital_readings enable row level security;

create policy "Owners read own vitals"
  on public.vital_readings for select
  using (auth.uid() = user_id);
''';

const String _kSyncEngineSample = '''import 'dart:async';

class OfflineSyncQueue {
  final List<Map<String, dynamic>> _pending = [];

  void enqueue(Map<String, dynamic> reading) {
    _pending.add(reading);
  }

  Future<int> flush(Future<void> Function(Map<String, dynamic>) uploader) async {
    var synced = 0;
    while (_pending.isNotEmpty) {
      final batch = _pending.first;
      await uploader(batch);
      _pending.removeAt(0);
      synced++;
    }
    return synced;
  }
}
''';

const String _kServerTsSample = '''import express from 'express';

const app = express();
app.use(express.json());

app.get('/health', (_req, res) => {
  res.json({ status: 'ok', engine: 'wafa-langgraph', port: 3333 });
});

app.listen(3333, () => {
  console.log('Wafa Local Engine listening on http://localhost:3333');
});
''';
