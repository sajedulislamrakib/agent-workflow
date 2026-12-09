import type {
  AppStatePreset,
  BlueprintData,
  ChatMessage,
  SessionItem,
  WorkspaceProject,
} from '../types/wafa';
import {
  FLUTTER_COMPONENT_HIERARCHY,
  FLUTTER_DELIVERABLE_FILES,
  FLUTTER_DESIGN_RATIONALE,
} from './flutterDeliverables';

const findDeliverable = (id: string) =>
  FLUTTER_DELIVERABLE_FILES.find((f) => f.id === id)?.content ?? '';

export const INITIAL_BLUEPRINT: BlueprintData = {
  id: 'bp-wafa-shell',
  projectName: 'wafa_architect_ai · macOS Material 3 Client',
  summary:
    'Feature-first Flutter desktop architecture with ThemeExtension design tokens, Riverpod SSE event stream, and persisted three-pane split view.',
  stack: ['Flutter', 'Dart', 'Supabase'],
  status: 'Awaiting approval',
  phases: [
    {
      id: 'p1',
      number: 1,
      title: 'Dependencies & macOS Window Chrome',
      fileCount: 3,
      status: 'done',
      items: [
        { id: 'p1-1', label: 'Configure pubspec.yaml (riverpod, multi_split_view, lucide_icons, re_highlight)', done: true },
        { id: 'p1-2', label: 'Set 1200x800 minimum window bounds via window_manager + hidden titlebar', done: true },
        { id: 'p1-3', label: 'Wire macos_window_utils traffic light insets and DragToMoveArea', done: true },
      ],
    },
    {
      id: 'p2',
      number: 2,
      title: 'Core Theme & Reusable Kit',
      fileCount: 6,
      status: 'done',
      items: [
        { id: 'p2-1', label: 'Implement WafaColors, WafaMetrics, and WafaTypography ThemeExtensions', done: true },
        { id: 'p2-2', label: 'Build WafaButton, WafaToolBadge, WafaStatusPill, and WafaCodeBlock', done: true },
        { id: 'p2-3', label: 'Enforce WCAG AA contrast and 1.2s soft-pulse animations honoring disableAnimations', done: true },
      ],
    },
    {
      id: 'p3',
      number: 3,
      title: 'State, SSE Stream & Workspace Engine',
      fileCount: 5,
      status: 'pending',
      items: [
        { id: 'p3-1', label: 'Define Dart 3 sealed AgentEvent union (thinking, toolStart, toolEnd, token, blueprint, fileWritten, error)', done: false },
        { id: 'p3-2', label: 'Persist split-pane widths and collapsed flags in SharedPreferences', done: false },
        { id: 'p3-3', label: 'Attach mock AgentStreamGateway with clean handoff to localhost:3333 SSE', done: false },
      ],
    },
    {
      id: 'p4',
      number: 4,
      title: 'Three-Pane Shell, Inspector & Command Palette',
      fileCount: 7,
      status: 'pending',
      items: [
        { id: 'p4-1', label: 'Compose SessionSidebar, ConversationalCanvas (max 760px), and WorkspaceInspector', done: false },
        { id: 'p4-2', label: 'Add 560px slide-over Inspector drawer when right pane is collapsed', done: false },
        { id: 'p4-3', label: 'Bind Cmd+K Command Palette, Cmd+N, Cmd+B, Cmd+\\, Cmd+Enter, Esc, Cmd+Shift+C', done: false },
      ],
    },
  ],
};

export const INITIAL_WORKSPACES: WorkspaceProject[] = [
  {
    id: 'ws-wafa-architect',
    name: 'wafa_architect_ai',
    rootPath: '~/workspaces/wafa_architect_ai',
    stack: ['Flutter', 'Dart'],
    description: 'Native macOS Flutter desktop client for Wafa Architect AI',
    files: [
      {
        id: 'folder:docs',
        name: 'docs',
        path: 'docs',
        type: 'folder',
        children: [
          {
            id: 'file:docs/01_design_rationale.md',
            name: '01_design_rationale.md',
            path: 'docs/01_design_rationale.md',
            type: 'file',
            language: 'markdown',
            content: `# Wafa Architect AI — Design Rationale\n\n${FLUTTER_DESIGN_RATIONALE}\n`,
          },
          {
            id: 'file:docs/02_component_hierarchy.md',
            name: '02_component_hierarchy.md',
            path: 'docs/02_component_hierarchy.md',
            type: 'file',
            language: 'markdown',
            content: `# Widget & Component Hierarchy\n\n\`\`\`text\n${FLUTTER_COMPONENT_HIERARCHY}\n\`\`\`\n`,
          },
        ],
      },
      {
        id: 'folder:lib',
        name: 'lib',
        path: 'lib',
        type: 'folder',
        children: [
          {
            id: 'folder:lib/core',
            name: 'core',
            path: 'lib/core',
            type: 'folder',
            children: [
              {
                id: 'folder:lib/core/theme',
                name: 'theme',
                path: 'lib/core/theme',
                type: 'folder',
                children: [
                  {
                    id: 'file:lib/core/theme/wafa_colors.dart',
                    name: 'wafa_colors.dart',
                    path: 'lib/core/theme/wafa_colors.dart',
                    type: 'file',
                    language: 'dart',
                    statusFlag: 'new',
                    content: findDeliverable('theme-colors'),
                  },
                  {
                    id: 'file:lib/core/theme/wafa_theme.dart',
                    name: 'wafa_theme.dart',
                    path: 'lib/core/theme/wafa_theme.dart',
                    type: 'file',
                    language: 'dart',
                    statusFlag: 'modified',
                    content: findDeliverable('theme-tokens'),
                  },
                ],
              },
            ],
          },
          {
            id: 'folder:lib/features',
            name: 'features',
            path: 'lib/features',
            type: 'folder',
            children: [
              {
                id: 'folder:lib/features/agent',
                name: 'agent',
                path: 'lib/features/agent',
                type: 'folder',
                children: [
                  {
                    id: 'folder:lib/features/agent/domain',
                    name: 'domain',
                    path: 'lib/features/agent/domain',
                    type: 'folder',
                    children: [
                      {
                        id: 'file:lib/features/agent/domain/agent_event.dart',
                        name: 'agent_event.dart',
                        path: 'lib/features/agent/domain/agent_event.dart',
                        type: 'file',
                        language: 'dart',
                        statusFlag: 'new',
                        content: findDeliverable('agent-events'),
                      },
                    ],
                  },
                ],
              },
              {
                id: 'folder:lib/features/debug',
                name: 'debug',
                path: 'lib/features/debug',
                type: 'folder',
                children: [
                  {
                    id: 'file:lib/features/debug/state_preset_controller.dart',
                    name: 'state_preset_controller.dart',
                    path: 'lib/features/debug/state_preset_controller.dart',
                    type: 'file',
                    language: 'dart',
                    content: findDeliverable('debug-states'),
                  },
                ],
              },
              {
                id: 'folder:lib/features/shell',
                name: 'shell',
                path: 'lib/features/shell',
                type: 'folder',
                children: [
                  {
                    id: 'folder:lib/features/shell/presentation',
                    name: 'presentation',
                    path: 'lib/features/shell/presentation',
                    type: 'folder',
                    children: [
                      {
                        id: 'file:lib/features/shell/presentation/wafa_shell_screen.dart',
                        name: 'wafa_shell_screen.dart',
                        path: 'lib/features/shell/presentation/wafa_shell_screen.dart',
                        type: 'file',
                        language: 'dart',
                        statusFlag: 'modified',
                        content: findDeliverable('macos-shell'),
                      },
                    ],
                  },
                ],
              },
            ],
          },
          {
            id: 'folder:lib/shared',
            name: 'shared',
            path: 'lib/shared',
            type: 'folder',
            children: [
              {
                id: 'folder:lib/shared/widgets',
                name: 'widgets',
                path: 'lib/shared/widgets',
                type: 'folder',
                children: [
                  {
                    id: 'file:lib/shared/widgets/wafa_controls.dart',
                    name: 'wafa_controls.dart',
                    path: 'lib/shared/widgets/wafa_controls.dart',
                    type: 'file',
                    language: 'dart',
                    content: findDeliverable('kit-buttons'),
                  },
                  {
                    id: 'file:lib/shared/widgets/wafa_blueprint_card.dart',
                    name: 'wafa_blueprint_card.dart',
                    path: 'lib/shared/widgets/wafa_blueprint_card.dart',
                    type: 'file',
                    language: 'dart',
                    statusFlag: 'new',
                    content: findDeliverable('kit-blueprint'),
                  },
                ],
              },
            ],
          },
          {
            id: 'file:lib/main.dart',
            name: 'main.dart',
            path: 'lib/main.dart',
            type: 'file',
            language: 'dart',
            content: findDeliverable('main-dart'),
          },
        ],
      },
      {
        id: 'file:pubspec.yaml',
        name: 'pubspec.yaml',
        path: 'pubspec.yaml',
        type: 'file',
        language: 'yaml',
        content: findDeliverable('pubspec'),
      },
    ],
  },
  {
    id: 'ws-pulse-health',
    name: 'pulse_health_supabase',
    rootPath: '~/workspaces/pulse_health_supabase',
    stack: ['Flutter', 'Supabase'],
    description: 'Offline-first biometric sync app with Supabase RLS & Riverpod',
    files: [
      {
        id: 'folder:supabase',
        name: 'supabase',
        path: 'supabase',
        type: 'folder',
        children: [
          {
            id: 'file:supabase/migrations/001_vitals_rls.sql',
            name: '001_vitals_rls.sql',
            path: 'supabase/migrations/001_vitals_rls.sql',
            type: 'file',
            language: 'sql',
            statusFlag: 'new',
            content: `-- Row Level Security for personal vitals telemetry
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

create policy "Owners insert own vitals"
  on public.vital_readings for insert
  with check (auth.uid() = user_id);
`,
          },
        ],
      },
      {
        id: 'folder:lib-pulse',
        name: 'lib',
        path: 'lib',
        type: 'folder',
        children: [
          {
            id: 'file:lib/sync_engine.dart',
            name: 'sync_engine.dart',
            path: 'lib/sync_engine.dart',
            type: 'file',
            language: 'dart',
            content: `import 'dart:async';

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
`,
          },
        ],
      },
    ],
  },
  {
    id: 'ws-langgraph-engine',
    name: 'wafa_local_engine',
    rootPath: '~/workspaces/wafa_local_engine',
    stack: ['Node.js'],
    description: 'Local Express + LangGraph SSE orchestrator running on localhost:3333',
    files: [
      {
        id: 'folder:src',
        name: 'src',
        path: 'src',
        type: 'folder',
        children: [
          {
            id: 'file:src/server.ts',
            name: 'server.ts',
            path: 'src/server.ts',
            type: 'file',
            language: 'typescript',
            content: `import express from 'express';

const app = express();
app.use(express.json());

app.get('/health', (_req, res) => {
  res.json({ status: 'ok', engine: 'wafa-langgraph', port: 3333 });
});

app.post('/api/agent/stream', (req, res) => {
  res.setHeader('Content-Type', 'text/event-stream');
  res.setHeader('Cache-Control', 'no-cache');
  res.setHeader('Connection', 'keep-alive');

  const emit = (event: string, payload: unknown) => {
    res.write(\`event: \${event}\\ndata: \${JSON.stringify(payload)}\\n\\n\`);
  };

  emit('thinking', { message: 'Indexing workspace graph...' });
  emit('done', { ok: true });
  res.end();
});

app.listen(3333, () => {
  console.log('Wafa Local Engine listening on http://localhost:3333');
});
`,
          },
        ],
      },
    ],
  },
];

export const INITIAL_SESSIONS: SessionItem[] = [
  {
    id: 'sess-wafa-m3',
    title: 'Wafa Architect macOS Material 3 Shell',
    updatedAtIso: '2026-12-08T12:18:00Z',
    displayTime: '12:18 PM',
    stack: 'Flutter',
    pinned: true,
    workspaceId: 'ws-wafa-architect',
    messages: [
      {
        id: 'm1',
        role: 'user',
        content:
          'Design the Material 3 ThemeExtension and three-pane macOS shell for Wafa Architect AI. Keep contrast warm and low-glare for late-night coding, and wire a typed AgentEvent stream contract so we can plug in our localhost:3333 LangGraph SSE backend next.',
        timestamp: '12:14 PM',
        attachedContext: ['wafa_architect_ai', 'pubspec.yaml'],
      },
      {
        id: 'm2',
        role: 'assistant',
        timestamp: '12:16 PM',
        activitySummary: 'Used 4 tools in 9.4s',
        activitiesExpandedDefault: false,
        activities: [
          {
            id: 't1',
            kind: 'rag',
            label: 'Searching Personal Codebase (Flutter)',
            status: 'done',
            durationLabel: '1.8s',
          },
          {
            id: 't2',
            kind: 'web',
            label: 'Searching pub.dev (multi_split_view, re_highlight)',
            status: 'done',
            durationLabel: '2.6s',
          },
          {
            id: 't3',
            kind: 'read',
            label: 'Reading lib/main.dart',
            status: 'done',
            durationLabel: '0.4s',
            filePath: 'lib/main.dart',
            workspaceId: 'ws-wafa-architect',
          },
          {
            id: 't4',
            kind: 'write',
            label: 'Writing lib/core/theme/wafa_theme.dart',
            status: 'done',
            durationLabel: '4.6s',
            filePath: 'lib/core/theme/wafa_theme.dart',
            workspaceId: 'ws-wafa-architect',
          },
        ],
        content: `I have mapped out the dark warm slate palette and modularized the design tokens into three composable \`ThemeExtension\` classes (\`WafaColors\`, \`WafaMetrics\`, \`WafaTypography\`) so no widget ever hardcodes a hex value or spacing literal.

### Key Architectural Decisions

| Layer | Implementation | Rationale |
|---|---|---|
| Color System | \`WafaColors.dark\` (#121418 → #28303D) | Low-glare elevation shifts with 1px subtle borders |
| Typography | Inter + Fira Code (ligatures enabled) | Crisp UI scannability paired with 13px/1.6 code legibility |
| SSE Boundary | Dart 3 \`sealed class AgentEvent\` | Exhaustive pattern matching before wiring \`localhost:3333\` |
| Pane Persistence | \`MultiSplitViewController\` + \`SharedPreferences\` | Guarantees >=520px canvas while saving user pane widths |

Here is the strongly typed \`AgentEvent\` stream interface you can plug directly into your Express + LangGraph SSE client:

\`\`\`dart:lib/features/agent/domain/agent_event.dart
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
\`\`\`

I have drafted the 4-phase implementation blueprint below. Review the phases or press **Cmd+Enter** to approve and begin scaffolding the remaining modules.`,
        blueprint: INITIAL_BLUEPRINT,
      },
    ],
  },
  {
    id: 'sess-supabase-rls',
    title: 'Supabase RLS & Offline Sync Queue',
    updatedAtIso: '2026-12-08T09:42:00Z',
    displayTime: '9:42 AM',
    stack: 'Supabase',
    workspaceId: 'ws-pulse-health',
    messages: [
      {
        id: 'm-sup-1',
        role: 'user',
        content: 'Audit the vitals table RLS policies and write a conflict-safe offline flush queue in Dart.',
        timestamp: '9:40 AM',
      },
      {
        id: 'm-sup-2',
        role: 'assistant',
        timestamp: '9:42 AM',
        activitySummary: 'Used 2 tools in 3.2s',
        activities: [
          {
            id: 'ts1',
            kind: 'read',
            label: 'Reading supabase/migrations/001_vitals_rls.sql',
            status: 'done',
            durationLabel: '0.6s',
            filePath: 'supabase/migrations/001_vitals_rls.sql',
            workspaceId: 'ws-pulse-health',
          },
          {
            id: 'ts2',
            kind: 'write',
            label: 'Writing lib/sync_engine.dart',
            status: 'done',
            durationLabel: '2.6s',
            filePath: 'lib/sync_engine.dart',
            workspaceId: 'ws-pulse-health',
          },
        ],
        content: `Your \`vital_readings\` migration correctly enables Row Level Security and scopes both \`SELECT\` and \`INSERT\` to \`auth.uid() = user_id\`.

I added a FIFO \`OfflineSyncQueue\` in \`lib/sync_engine.dart\` that only removes records after the upstream Supabase insert confirms, preventing telemetry loss during flaky cellular handoffs.`,
      },
    ],
  },
  {
    id: 'sess-langgraph-sse',
    title: 'LangGraph SSE Backpressure & Heartbeat',
    updatedAtIso: '2026-12-07T15:15:00Z',
    displayTime: 'Yesterday',
    stack: 'Node.js',
    workspaceId: 'ws-langgraph-engine',
    messages: [
      {
        id: 'm-lg-1',
        role: 'user',
        content: 'How should we emit tool_start and tool_end SSE frames on localhost:3333 without dropping tokens?',
        timestamp: 'Yesterday',
      },
      {
        id: 'm-lg-2',
        role: 'assistant',
        timestamp: 'Yesterday',
        activitySummary: 'Used 1 tool in 1.1s',
        activities: [
          {
            id: 'tlg1',
            kind: 'read',
            label: 'Reading src/server.ts',
            status: 'done',
            durationLabel: '1.1s',
            filePath: 'src/server.ts',
            workspaceId: 'ws-langgraph-engine',
          },
        ],
        content: `Disable response compression on the \`/api/agent/stream\` route and send a 15-second SSE comment heartbeat (\`: keep-alive\\n\\n\`) so macOS \`HttpClient\` never recycles idle sockets during long RAG indexing steps.`,
      },
    ],
  },
  {
    id: 'sess-nextjs-cache',
    title: 'Next.js Marketing Docs Revalidation',
    updatedAtIso: '2026-12-04T16:30:00Z',
    displayTime: 'Dec 4',
    stack: 'Next.js',
    workspaceId: 'ws-wafa-architect',
    messages: [
      {
        id: 'm-nx-1',
        role: 'user',
        content: 'Review our tag-based revalidation strategy for the Wafa Tech Lab release notes.',
        timestamp: 'Dec 4',
      },
      {
        id: 'm-nx-2',
        role: 'assistant',
        timestamp: 'Dec 4',
        content: `Scope cache tags per release channel (\`releases:stable\`, \`releases:canary\`) rather than invalidating the root layout. That trims cold regeneration latency by ~65% during release pushes.`,
      },
    ],
  },
  {
    id: 'sess-rag-chunking',
    title: 'AST-Aware Dart Chunking for Personal RAG',
    updatedAtIso: '2026-11-22T11:05:00Z',
    displayTime: 'Nov 22',
    stack: 'Dart',
    workspaceId: 'ws-wafa-architect',
    messages: [
      {
        id: 'm-rag-1',
        role: 'user',
        content: 'Compare token-window chunking vs Dart AST symbol boundaries for codebase retrieval.',
        timestamp: 'Nov 22',
      },
      {
        id: 'm-rag-2',
        role: 'assistant',
        timestamp: 'Nov 22',
        content: `Splitting at top-level \`class\`, \`mixin\`, and \`extension\` declarations with a 60-token import header improves widget recall significantly because \`ThemeExtension\` lookups stay attached to their build methods.`,
      },
    ],
  },
];

export const STATE_PRESET_META: {
  id: AppStatePreset;
  label: string;
  description: string;
}[] = [
  { id: 'idle', label: 'Idle · Active Workspace', description: 'Completed thread, collapsed timeline, interactive blueprint' },
  { id: 'streaming', label: 'Streaming Response', description: 'Token-by-token streaming text with Stop generation control' },
  { id: 'tool-running', label: 'Tool Running', description: 'Expanded live timeline with sky-pulsing and queued badges' },
  { id: 'blueprint-approval', label: 'Blueprint Awaiting Approval', description: 'Amber approval banner ready for Cmd+Enter or revision' },
  { id: 'building', label: 'Build In Progress', description: 'Phases executing live with newly generated files highlighted' },
  { id: 'tool-error', label: 'Error (Tool Failed + Retry)', description: 'Failed tool badge with expandable details and Retry button' },
  { id: 'engine-offline', label: 'Engine Offline', description: 'Red disconnected pill in title bar with Retry ghost button' },
  { id: 'empty-sessions', label: 'Empty Session List', description: 'Clean sidebar empty state + centered 4-card New Session canvas' },
  { id: 'no-workspaces', label: 'No Workspaces Yet', description: 'Explorer empty state + Inspector select-a-file empty state' },
  { id: 'long-code', label: 'Long Code File', description: 'Expanded Code Inspector on 180+ line Dart ThemeData file' },
  { id: 'loading-skeletons', label: 'Loading Skeletons', description: 'Shimmer placeholders across sidebar, chat canvas, and tree' },
];

export function buildPresetMessages(preset: AppStatePreset): ChatMessage[] | null {
  if (preset === 'tool-running') {
    return [
      {
        id: 'pr-u1',
        role: 'user',
        content: 'Inspect my Flutter theme tokens and scaffold the responsive Command Palette modal with keyboard traversal.',
        timestamp: 'Just now',
      },
      {
        id: 'pr-a1',
        role: 'assistant',
        timestamp: 'Just now',
        isStreaming: true,
        activitiesExpandedDefault: true,
        activities: [
          {
            id: 'tr1',
            kind: 'rag',
            label: 'Searching Personal Codebase (Flutter)',
            status: 'done',
            durationLabel: '1.4s',
          },
          {
            id: 'tr2',
            kind: 'web',
            label: 'Searching pub.dev (flutter_animate 4.5)',
            status: 'done',
            durationLabel: '2.1s',
          },
          {
            id: 'tr3',
            kind: 'read',
            label: 'Reading lib/core/theme/wafa_theme.dart',
            status: 'done',
            durationLabel: '0.3s',
            filePath: 'lib/core/theme/wafa_theme.dart',
            workspaceId: 'ws-wafa-architect',
          },
          {
            id: 'tr4',
            kind: 'write',
            label: 'Writing lib/shared/widgets/wafa_controls.dart',
            status: 'running',
            filePath: 'lib/shared/widgets/wafa_controls.dart',
            workspaceId: 'ws-wafa-architect',
          },
          {
            id: 'tr5',
            kind: 'write',
            label: 'Writing lib/features/shell/presentation/wafa_shell_screen.dart',
            status: 'queued',
            filePath: 'lib/features/shell/presentation/wafa_shell_screen.dart',
            workspaceId: 'ws-wafa-architect',
          },
        ],
        content: 'Synthesizing keyboard intent bindings (`Cmd+K`, `ArrowUp/Down`, `Enter`) and matching the 560px centered modal geometry to `WafaMetrics.overlayShadow`...',
      },
    ];
  }

  if (preset === 'tool-error') {
    return [
      {
        id: 'err-u1',
        role: 'user',
        content: 'Search Tavily for the latest macos_window_utils breaking changes in Flutter 3.24 and update our title bar.',
        timestamp: '12:22 PM',
      },
      {
        id: 'err-a1',
        role: 'assistant',
        timestamp: '12:22 PM',
        activitiesExpandedDefault: true,
        activities: [
          {
            id: 'te1',
            kind: 'read',
            label: 'Reading lib/main.dart',
            status: 'done',
            durationLabel: '0.3s',
            filePath: 'lib/main.dart',
            workspaceId: 'ws-wafa-architect',
          },
          {
            id: 'te2',
            kind: 'web',
            label: 'Searching pub.dev via Tavily',
            status: 'failed',
            durationLabel: '4.8s',
            errorDetails:
              'Upstream Tavily proxy returned HTTP 504 Gateway Timeout after 4800ms (endpoint: localhost:3333/tools/tavily). Local codebase RAG remains healthy.',
          },
        ],
        content:
          'The web lookup timed out while querying `pub.dev` through the local Tavily bridge. You can retry the tool call below or proceed using your cached local codebase index.',
      },
    ];
  }

  if (preset === 'building') {
    const buildingBlueprint: BlueprintData = {
      ...INITIAL_BLUEPRINT,
      status: 'Building',
      phases: INITIAL_BLUEPRINT.phases.map((p) => {
        if (p.number <= 2) {
          return {
            ...p,
            status: 'done',
            items: p.items.map((it) => ({ ...it, done: true })),
          };
        }
        if (p.number === 3) {
          return {
            ...p,
            status: 'running',
            items: p.items.map((it, idx) => ({ ...it, done: idx === 0 })),
          };
        }
        return { ...p, status: 'pending' };
      }),
    };

    return [
      {
        id: 'bld-u1',
        role: 'user',
        content: 'Approved. Build out Phase 3 and wire the AgentEvent stream into our workspace state.',
        timestamp: '12:24 PM',
      },
      {
        id: 'bld-a1',
        role: 'assistant',
        timestamp: '12:24 PM',
        isStreaming: true,
        activitiesExpandedDefault: true,
        activities: [
          {
            id: 'tb1',
            kind: 'write',
            label: 'Writing lib/features/agent/domain/agent_event.dart',
            status: 'done',
            durationLabel: '1.9s',
            filePath: 'lib/features/agent/domain/agent_event.dart',
            workspaceId: 'ws-wafa-architect',
          },
          {
            id: 'tb2',
            kind: 'write',
            label: 'Writing lib/features/shell/presentation/wafa_shell_screen.dart',
            status: 'running',
            filePath: 'lib/features/shell/presentation/wafa_shell_screen.dart',
            workspaceId: 'ws-wafa-architect',
          },
        ],
        content:
          'Blueprint approved. Phase 1 and Phase 2 verified clean; currently generating Phase 3 SSE stream handlers and updating `wafa_shell_screen.dart`.',
        blueprint: buildingBlueprint,
      },
    ];
  }

  return null;
}

export const MODEL_OPTIONS = [
  'Gemini 2.5 Pro',
  'Gemini 2.5 Flash',
  'Claude 3.7 Sonnet (Local Proxy)',
  'Qwen 2.5 Coder 32B (Ollama)',
];

export const STACK_OPTIONS = [
  'Flutter + Supabase',
  'Flutter + Riverpod',
  'Next.js + Postgres',
  'Node.js + LangGraph',
];

export const QUICK_ACTION_PROMPTS: { label: string; prompt: string }[] = [
  {
    label: 'List Workspaces',
    prompt: 'List all active workspaces under ~/workspaces and summarize their stack health.',
  },
  {
    label: 'Scaffold Flutter App',
    prompt: 'Propose a 4-phase Blueprint for a new macOS Flutter Material 3 feature module with Riverpod.',
  },
  {
    label: 'Search Latest Docs',
    prompt: 'Search pub.dev for the latest multi_split_view and macos_window_utils desktop patterns.',
  },
  {
    label: 'Review My Code',
    prompt: 'Review lib/core/theme/wafa_theme.dart and lib/features/shell/presentation/wafa_shell_screen.dart for WCAG AA contrast and null-safety edge cases.',
  },
];

export const WELCOME_SUGGESTION_CARDS = [
  {
    id: 'sug-scaffold',
    title: 'Scaffold an app',
    subtitle: 'Generate a 4-phase Flutter + Supabase architecture blueprint',
    prompt: 'Propose a 4-phase Blueprint to scaffold an offline-first Flutter macOS dashboard with Supabase auth.',
  },
  {
    id: 'sug-inspect',
    title: 'Inspect a workspace',
    subtitle: 'Audit files, dependencies, and state boundaries in wafa_architect_ai',
    prompt: 'Inspect the wafa_architect_ai workspace and summarize the ThemeExtension and shell architecture.',
  },
  {
    id: 'sug-review',
    title: 'Review architecture',
    subtitle: 'Stress-test your SSE AgentEvent contract and error recovery flow',
    prompt: 'Review lib/features/agent/domain/agent_event.dart for reconnect safety and cancellation edge cases.',
  },
  {
    id: 'sug-research',
    title: 'Research a package',
    subtitle: 'Compare pub.dev desktop packages for split views and code highlighting',
    prompt: 'Compare re_highlight vs flutter_highlight and multi_split_view for a 60fps macOS Flutter editor.',
  },
];
