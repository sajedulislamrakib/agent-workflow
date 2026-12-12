import 'package:wafa_architect_ai/core/error/either.dart';
import 'package:wafa_architect_ai/core/error/failures.dart';
import 'package:wafa_architect_ai/features/chat/domain/chat_models.dart';
import 'package:wafa_architect_ai/features/engine/domain/tool_activity.dart';
import 'package:wafa_architect_ai/features/sessions/domain/session_models.dart';
import 'package:wafa_architect_ai/features/sessions/domain/session_repository.dart';

/// Default blueprint matching the Wafa Architect AI design brief.
const BlueprintData kInitialBlueprint = BlueprintData(
  id: 'bp-wafa-shell',
  projectName: 'wafa_architect_ai · macOS Material 3 Client',
  summary:
      'Feature-first Flutter desktop architecture with ThemeExtension design tokens, Riverpod SSE event stream, and persisted three-pane split view.',
  stack: ['Flutter', 'Dart', 'Supabase'],
  status: BlueprintStatus.awaitingApproval,
  phases: [
    BlueprintPhase(
      id: 'p1',
      number: 1,
      title: 'Dependencies & macOS Window Chrome',
      fileCount: 3,
      status: PhaseStatus.done,
      items: [
        BlueprintPhaseItem(
          id: 'p1-1',
          label:
              'Configure pubspec.yaml (riverpod, multi_split_view, lucide_icons_flutter, re_highlight)',
          done: true,
        ),
        BlueprintPhaseItem(
          id: 'p1-2',
          label:
              'Set 1200x800 minimum window bounds via window_manager + hidden titlebar',
          done: true,
        ),
        BlueprintPhaseItem(
          id: 'p1-3',
          label: 'Wire native traffic light insets and DragToMoveArea',
          done: true,
        ),
      ],
    ),
    BlueprintPhase(
      id: 'p2',
      number: 2,
      title: 'Core Theme & Reusable Kit',
      fileCount: 6,
      status: PhaseStatus.done,
      items: [
        BlueprintPhaseItem(
          id: 'p2-1',
          label:
              'Implement WafaColors, WafaMetrics, and WafaTypography ThemeExtensions',
          done: true,
        ),
        BlueprintPhaseItem(
          id: 'p2-2',
          label:
              'Build WafaButton, WafaToolBadge, WafaStatusPill, and WafaCodeBlock',
          done: true,
        ),
        BlueprintPhaseItem(
          id: 'p2-3',
          label:
              'Enforce WCAG AA contrast and 1.2s soft-pulse animations honoring disableAnimations',
          done: true,
        ),
      ],
    ),
    BlueprintPhase(
      id: 'p3',
      number: 3,
      title: 'State, SSE Stream & Workspace Engine',
      fileCount: 5,
      status: PhaseStatus.pending,
      items: [
        BlueprintPhaseItem(
          id: 'p3-1',
          label:
              'Define Dart 3 sealed AgentEvent union (thinking, toolStart, toolEnd, token, blueprint, fileWritten, error)',
          done: false,
        ),
        BlueprintPhaseItem(
          id: 'p3-2',
          label:
              'Persist split-pane widths and collapsed flags in SharedPreferences',
          done: false,
        ),
        BlueprintPhaseItem(
          id: 'p3-3',
          label:
              'Attach mock AgentRepository with clean handoff to localhost:3333 SSE',
          done: false,
        ),
      ],
    ),
    BlueprintPhase(
      id: 'p4',
      number: 4,
      title: 'Three-Pane Shell, Inspector & Command Palette',
      fileCount: 7,
      status: PhaseStatus.pending,
      items: [
        BlueprintPhaseItem(
          id: 'p4-1',
          label:
              'Compose SessionsSidebar, ChatCanvas (max 760px), and WorkspaceInspector',
          done: false,
        ),
        BlueprintPhaseItem(
          id: 'p4-2',
          label:
              'Add 560px slide-over Inspector drawer when right pane is collapsed',
          done: false,
        ),
        BlueprintPhaseItem(
          id: 'p4-3',
          label:
              'Bind Cmd+K Command Palette, Cmd+N, Cmd+B, Cmd+\\, Cmd+Enter, Esc, Cmd+Shift+C',
          done: false,
        ),
      ],
    ),
  ],
);

class MockSessionRepository implements SessionRepository {
  @override
  Future<Either<Failure, List<SessionItem>>> fetchSessions() async =>
      Right(loadInitialSessions());

  @override
  Future<Either<Failure, SessionItem>> fetchSession(String sessionId) async {
    for (final s in loadInitialSessions()) {
      if (s.id == sessionId) return Right(s);
    }
    return Left(ServerFailure(message: 'Unknown session $sessionId', statusCode: 404));
  }

  @override
  Future<Either<Failure, Unit>> deleteSession(String sessionId) async =>
      const Right(unit);

  const MockSessionRepository();

  @override
  Future<void> saveSessions(List<SessionItem> sessions) async {}

  @override
  List<SessionItem> loadInitialSessions() {
    final now = DateTime.now();
    final todayMorning = DateTime(now.year, now.month, now.day, 9, 42);
    final todayNoon = DateTime(now.year, now.month, now.day, 12, 18);
    final yesterday = now.subtract(const Duration(days: 1));
    final fourDaysAgo = now.subtract(const Duration(days: 4));
    final sixteenDaysAgo = now.subtract(const Duration(days: 16));

    return [
      SessionItem(
        id: 'sess-wafa-m3',
        title: 'Wafa Architect macOS Material 3 Shell',
        updatedAt: todayNoon,
        displayTime: '12:18 PM',
        stack: 'Flutter',
        pinned: true,
        workspaceId: 'ws-wafa-architect',
        messages: [
          const ChatMessage(
            id: 'm1',
            role: ChatRole.user,
            content:
                'Design the Material 3 ThemeExtension and three-pane macOS shell for Wafa Architect AI. Keep contrast warm and low-glare for late-night coding, and wire a typed AgentEvent stream contract so we can plug in our localhost:3333 LangGraph SSE backend next.',
            timestamp: '12:14 PM',
            attachedContext: ['wafa_architect_ai', 'pubspec.yaml'],
          ),
          ChatMessage(
            id: 'm2',
            role: ChatRole.assistant,
            timestamp: '12:16 PM',
            activitySummary: 'Used 4 tools in 9.4s',
            activitiesExpandedDefault: false,
            activities: const [
              ToolActivity(
                id: 't1',
                kind: ToolKind.rag,
                label: 'Searching Personal Codebase (Flutter)',
                status: ToolStatus.done,
                durationLabel: '1.8s',
              ),
              ToolActivity(
                id: 't2',
                kind: ToolKind.web,
                label: 'Searching pub.dev (multi_split_view, re_highlight)',
                status: ToolStatus.done,
                durationLabel: '2.6s',
              ),
              ToolActivity(
                id: 't3',
                kind: ToolKind.read,
                label: 'Reading lib/main.dart',
                status: ToolStatus.done,
                durationLabel: '0.4s',
                filePath: 'lib/main.dart',
                workspaceId: 'ws-wafa-architect',
              ),
              ToolActivity(
                id: 't4',
                kind: ToolKind.write,
                label: 'Writing lib/core/theme/wafa_theme.dart',
                status: ToolStatus.done,
                durationLabel: '4.6s',
                filePath: 'lib/core/theme/wafa_theme.dart',
                workspaceId: 'ws-wafa-architect',
              ),
            ],
            content: '''
I have mapped out the dark warm slate palette and modularized the design tokens into three composable `ThemeExtension` classes (`WafaColors`, `WafaMetrics`, `WafaTypography`) so no widget ever hardcodes a hex value or spacing literal.

### Key Architectural Decisions

| Layer | Implementation | Rationale |
|---|---|---|
| Color System | `WafaColors.dark` (#121418 -> #28303D) | Low-glare elevation shifts with 1px subtle borders |
| Typography | Inter + Fira Code (ligatures enabled) | Crisp UI scannability paired with 13px/1.6 code legibility |
| SSE Boundary | Dart 3 `sealed class AgentEvent` | Exhaustive pattern matching before wiring `localhost:3333` |
| Pane Persistence | `MultiSplitViewController` + `SharedPreferences` | Guarantees >=520px canvas while saving user pane widths |

Here is the strongly typed `AgentEvent` stream interface you can plug directly into your Express + LangGraph SSE client:

```dart:lib/features/engine/domain/agent_event.dart
@immutable
sealed class AgentEvent {
  const AgentEvent({required this.timestamp});
  final DateTime timestamp;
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
```

I have drafted the 4-phase implementation blueprint below. Review the phases or press **Cmd+Enter** to approve and begin scaffolding the remaining modules.''',
            blueprint: kInitialBlueprint,
          ),
        ],
      ),
      SessionItem(
        id: 'sess-supabase-rls',
        title: 'Supabase RLS & Offline Sync Queue',
        updatedAt: todayMorning,
        displayTime: '9:42 AM',
        stack: 'Supabase',
        workspaceId: 'ws-pulse-health',
        messages: const [
          ChatMessage(
            id: 'm-sup-1',
            role: ChatRole.user,
            content:
                'Audit the vitals table RLS policies and write a conflict-safe offline flush queue in Dart.',
            timestamp: '9:40 AM',
          ),
          ChatMessage(
            id: 'm-sup-2',
            role: ChatRole.assistant,
            timestamp: '9:42 AM',
            activitySummary: 'Used 2 tools in 3.2s',
            activities: [
              ToolActivity(
                id: 'ts1',
                kind: ToolKind.read,
                label: 'Reading supabase/migrations/001_vitals_rls.sql',
                status: ToolStatus.done,
                durationLabel: '0.6s',
                filePath: 'supabase/migrations/001_vitals_rls.sql',
                workspaceId: 'ws-pulse-health',
              ),
              ToolActivity(
                id: 'ts2',
                kind: ToolKind.write,
                label: 'Writing lib/sync_engine.dart',
                status: ToolStatus.done,
                durationLabel: '2.6s',
                filePath: 'lib/sync_engine.dart',
                workspaceId: 'ws-pulse-health',
              ),
            ],
            content:
                'Your `vital_readings` migration correctly enables Row Level Security and scopes both `SELECT` and `INSERT` to `auth.uid() = user_id`.\n\nI added a FIFO `OfflineSyncQueue` in `lib/sync_engine.dart` that only removes records after the upstream Supabase insert confirms, preventing telemetry loss during flaky cellular handoffs.',
          ),
        ],
      ),
      SessionItem(
        id: 'sess-langgraph-sse',
        title: 'LangGraph SSE Backpressure & Heartbeat',
        updatedAt: yesterday,
        displayTime: 'Yesterday',
        stack: 'Node.js',
        workspaceId: 'ws-langgraph-engine',
        messages: const [
          ChatMessage(
            id: 'm-lg-1',
            role: ChatRole.user,
            content:
                'How should we emit tool_start and tool_end SSE frames on localhost:3333 without dropping tokens?',
            timestamp: 'Yesterday',
          ),
          ChatMessage(
            id: 'm-lg-2',
            role: ChatRole.assistant,
            timestamp: 'Yesterday',
            activitySummary: 'Used 1 tool in 1.1s',
            activities: [
              ToolActivity(
                id: 'tlg1',
                kind: ToolKind.read,
                label: 'Reading src/server.ts',
                status: ToolStatus.done,
                durationLabel: '1.1s',
                filePath: 'src/server.ts',
                workspaceId: 'ws-langgraph-engine',
              ),
            ],
            content:
                'Disable response compression on the `/api/agent/stream` route and send a 15-second SSE comment heartbeat (`: keep-alive\\n\\n`) so macOS `HttpClient` never recycles idle sockets during long RAG indexing steps.',
          ),
        ],
      ),
      SessionItem(
        id: 'sess-nextjs-cache',
        title: 'Next.js Marketing Docs Revalidation',
        updatedAt: fourDaysAgo,
        displayTime: '4d ago',
        stack: 'Next.js',
        workspaceId: 'ws-wafa-architect',
        messages: const [
          ChatMessage(
            id: 'm-nx-1',
            role: ChatRole.user,
            content:
                'Review our tag-based revalidation strategy for the Wafa Tech Lab release notes.',
            timestamp: '4d ago',
          ),
          ChatMessage(
            id: 'm-nx-2',
            role: ChatRole.assistant,
            timestamp: '4d ago',
            content:
                'Scope cache tags per release channel (`releases:stable`, `releases:canary`) rather than invalidating the root layout. That trims cold regeneration latency by ~65% during release pushes.',
          ),
        ],
      ),
      SessionItem(
        id: 'sess-rag-chunking',
        title: 'AST-Aware Dart Chunking for Personal RAG',
        updatedAt: sixteenDaysAgo,
        displayTime: '16d ago',
        stack: 'Dart',
        workspaceId: 'ws-wafa-architect',
        messages: const [
          ChatMessage(
            id: 'm-rag-1',
            role: ChatRole.user,
            content:
                'Compare token-window chunking vs Dart AST symbol boundaries for codebase retrieval.',
            timestamp: '16d ago',
          ),
          ChatMessage(
            id: 'm-rag-2',
            role: ChatRole.assistant,
            timestamp: '16d ago',
            content:
                'Splitting at top-level `class`, `mixin`, and `extension` declarations with a 60-token import header improves widget recall significantly because `ThemeExtension` lookups stay attached to their build methods.',
          ),
        ],
      ),
    ];
  }
}
