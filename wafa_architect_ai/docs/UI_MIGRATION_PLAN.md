# UI Migration Plan — Aligning Wafa Architect AI with the Expanded Local Engine

> Read-only architectural audit of the current Flutter macOS client, followed by a
> wave-by-wave execution plan to close the gap against the backend at
> `http://localhost:3333` (global project paths, token-by-token SSE + `fastMode`,
> local-first Ollama `qwen2.5-coder:7b` + `gemini-3.8-flash` router, specialist
> agent lanes, Git worktrees, Agile sprint backlog, MCP Hub, and Autonomous
> Orchestrator).
>
> **Status:** Audit only. No `lib/` or `macos/` code was modified.
> **Audited revision:** `wafa_architect_ai` v1.4.2+42 (Flutter/Dart SDK `^3.13.2`).
> **Design reference:** see [`design.md`](./design.md).

---

## 1. Current Architecture Audit

### 1.1 Folder Structure

Feature-first Clean Architecture under `lib/`, plus a shared `core/`:

```
wafa_architect_ai/
├── pubspec.yaml                     # deps + bundled Inter / FiraCode fonts
├── lib/
│   ├── main.dart                    # window_manager bootstrap + ProviderScope + MaterialApp
│   ├── core/
│   │   ├── constants/               # layout_limits.dart, wafa_shortcuts.dart
│   │   ├── error/                   # either.dart, failures.dart (sealed Failure)
│   │   ├── network/                 # api_endpoints.dart (single source of truth), dio_client.dart
│   │   ├── theme/                   # wafa_colors / wafa_metrics / wafa_typography / wafa_theme
│   │   ├── utils/                   # code_highlighter, date_buckets, macos_actions
│   │   └── widgets/                 # shared kit (button, chip, badge, pill, code block...)
│   └── features/                    # each = data / domain / application / presentation
│       ├── chat/       (controller, chat_models, canvas, message widgets, composer, blueprint, activity)
│       ├── engine/     (agent_event, agent_repository, sse parser/repo, mock repo, engine_config)
│       ├── sessions/   (models, local + mock repos, sessions controller, sidebar, row)
│       ├── shell/      (layout/theme/state-preset controllers, title bar, command palette, settings)
│       └── workspace/  (models, local/remote/mock repos, controller, tree, inspector, slide-over)
├── macos/Runner/                    # AppDelegate, MainFlutterWindow, entitlements, Info.plist
├── test/                            # 11 test suites (unit + widget + clean-arch guard)
└── app_documents/                   # prior plans (real_api_discovery / integration)
```

- **Total Dart LOC (lib):** ~13,150 across 63 files.
- **Largest files:** `wafa_shell_screen.dart` (798), `command_palette_dialog.dart` (515),
  `mock_workspace_repository.dart` (499), `smart_composer.dart` (471),
  `chat_controller.dart` (437), `blueprint_card.dart` (433).
- **Layering rule enforced:** `domain/` and `presentation/` never import `package:dio`.

### 1.2 State Management

- **`flutter_riverpod` `^3.5.0`** exclusively. All feature state is `Notifier` +
  `NotifierProvider` (no `StateNotifierProvider` anywhere).
- **Single-writer controllers:**
  | Owner | Provider | State |
  |---|---|---|
  | `LayoutController` | `layoutControllerProvider` | pane widths/visibility/view mode, persisted in `SharedPreferences` |
  | `SessionsController` | `sessionsControllerProvider` | session list, active session, messages |
  | `WorkspaceController` | `workspaceControllerProvider` | workspace tree, open tabs, line-wrap/font-size |
  | `EngineController` | `engineControllerProvider` | health polling, auto-retry, `CancelToken` lifecycle |
  | `ChatController` | `chatControllerProvider` | streaming run, source of `AgentEvent` dispatch |
  | `StatePresetController` | `statePresetProvider` | 11 deterministic preview states |
  | `ThemeController` | `themeControllerProvider` | `ThemeMode` (dark/light/system) |
  | `ToastController` | `toastControllerProvider` | transient toasts |
  | `ModelContextController` | `modelContextProvider` | endpoint + model + stack selection |
- `SharedPreferences` is injected via `sharedPreferencesProvider` override in `main.dart`.
- Repository providers: `agentRepositoryProvider`, `workspaceRepositoryProvider`,
  `sessionRepositoryProvider`.

### 1.3 HTTP / Dio Client Setup

- **`dio ^5.11.1`** for every HTTP call and SSE stream. No `package:http`.
- `DioClientFactory.create()` in `lib/core/network/dio_client.dart` builds a `Dio`
  with base URL normalization, `connectTimeout` (10s), `receiveTimeout` (5m),
  `Content-Type: application/json`.
- **Two Dio instances** are created (engine + workspace), each built from the live
  `modelContextProvider.endpoint` and disposed via `ref.onDispose(dio.close)`.
- **SSE:** `POST /api/chat/stream` with `ResponseType.stream` + `Accept: text/event-stream`;
  `SseAgentRepository` bridges the pure-Dart `AgentCancellationToken` to a
  `dio.CancelToken`, and `SseEventParser` decodes UTF-8 lines incrementally.
- **Health polling:** `GET /api/health` every 5s with a 3s timeout and 3s auto-retry;
  `Esc`/Stop binds the cancel token so the socket closes immediately.

### 1.4 Existing API Endpoints Called

All endpoints live in `lib/core/network/api_endpoints.dart`.

| Method | Path | Used by | Purpose |
|---|---|---|---|
| `GET` | `/api/health` | `SseAgentRepository.checkHealth` | engine/status/engineName |
| `POST` | `/api/chat/stream` | `SseAgentRepository.sendPrompt` | SSE agent stream |
| `POST` | `/api/reset` | `SseAgentRepository.resetSession` | clear server conversation memory |
| `GET` | `/api/workspaces` | `RemoteWorkspaceRepository.loadWorkspaces` | project list + flat file paths |
| `GET` | `/api/workspaces/:project/file?path=` | `RemoteWorkspaceRepository.readFileContent` | file content |

**Request payload actually sent today:** `{ "sessionId", "message" }` only.
`model`, `stack`, and `workspaceId` are passed into `sendPrompt` by the controller
but are **dropped** by `SseAgentRepository` and never transmitted.

**SSE frames currently parsed:** `tool_start`, `tool_end`, `message`, `error`, `done`.
`message` is treated as a **full** Markdown reply mapped to `AgentTokenEvent`.

---

## 2. Existing UI Inventory

### 2.1 Chat UI

- `ChatCanvas` — 760px max prose column, floating `SmartComposer`, auto-scroll
  (respects reduce-motion), skeleton loader, empty state with 4 quick prompts.
- `AssistantMessageColumn` / `UserMessageBubble` — avatar, Markdown (GFM tables +
  code), streaming caret, `WafaCodeBlock` with `dart:path` header → inspector.
- `ActivityTimeline` — collapsible; collapses to `"Used N tools in Xs"`; failed
  tools expand to error details + `Retry`.
- `WafaToolBadge` — `queued`/`running` (pulse)/`done`/`failed`, file links.
- `BlueprintCard` — 4 collapsible phases, inline "Request Revision", "Copy Plan",
  "Approve & Build" (`Cmd+Enter`), live phase progression (currently **faked with
  `Timer`s** in `ChatController.approveBlueprint`, not driven by the backend).
- `SmartComposer` — 1–8 lines, Enter/Shift+Enter, attach-context popover, offline
  banner + Retry, Stop button.

### 2.2 SSE Stream Parser

`SseEventParser` handles `event:`/`data:` lines, `: keep-alive` heartbeats, and
`[DONE]`, and maps frames to the sealed `AgentEvent` union. **Only 4 of the 7
declared event variants are reachable from the real backend**
(`AgentThinkingEvent`, `AgentBlueprintEvent`, `AgentFileWrittenEvent` are defined
but never emitted by `mapJsonToEvent`).

### 2.3 Sidebar Drawers / Panels

- Left: `SessionsSidebar` (280px default) — search field, date buckets
  (Today/Yesterday/Previous 7 Days/Earlier), pin/rename/delete, Settings + States
  footer, `v1.4.2` tag.
- Right: `RightPanel` (380px, 320–560px) — Tree / Code / Split toggle, workspace
  dropdown, `WorkspaceTree` (amber AI-changed dots, right-click Copy path / Reveal
  in Finder / Open in VS Code), `CodeInspectorBody`.
- `SlideOverInspectorDrawer` — 560px overlay when the right pane is collapsed.
- Overlays: `CommandPaletteDialog` (560px, Cmd+K), `SettingsModal`,
  `StateSwitcherPopover`, `WafaToastStack`.

### 2.4 Code Preview Widgets

- `CodeInspectorBody` — closable tabs (middle-click close), Copy Code / VS Code /
  Wrap / font stepper toolbar, sticky breadcrumb, line-numbered viewport.
- `HighlightedCodeLines` (`core/utils/code_highlighter.dart`) + `WafaCodeBlock` —
  `re_highlight`-based syntax highlighting, 11 language inference.

### 2.5 macOS Runner

- `MainFlutterWindow.swift`: 1440×900 default, min 1200×800, hidden title bar,
  full-size content view, dark `#121418` background.
- `AppDelegate.swift`: standard `FlutterAppDelegate`.
- Entitlements: **App Sandbox disabled** in Debug + Release (for local disk
  scanning + Finder/VS Code); `network.client` enabled; `network.server` in Debug.
- `Info.plist`: display name "Wafa Architect AI", no custom URL schemes.

---

## 3. Gap Checklist vs Target Backend

Legend: **EXISTS** · **PARTIAL** · **MISSING**

| # | Target capability | Current state | Gap |
|---|---|---|---|
| G1 | **Global project paths `/api/project/*`** | **MISSING** | Client only knows `/api/workspaces` keyed by project *name*; `rootPath` is a fake `workspaces/<name>`. No absolute/global path registration, no project picker (NSOpenPanel/`file_selector`), no `/api/project/*` routes. |
| G2 | **Token-by-token SSE `token` events + `fastMode`** | **PARTIAL** | Parser maps a single full `message` → `AgentTokenEvent`; no `token`/`delta` event, no incremental cadence handling. `fastMode` is never modeled or sent; request body carries only `sessionId`+`message`. |
| G3 | **Local-first Ollama `qwen2.5-coder:7b` + `gemini-3.8-flash` router** | **PARTIAL** | `kModelOptions` is a hardcoded list ("Gemini 2.5 Pro", "Claude 3.7 Sonnet", "Qwen 2.5 Coder 32B"); selected `model`/`stack` are never transmitted. No router/lane indicator, no local-first vs cloud preference. |
| G4 | **Specialist agent lanes** | **MISSING** | No lane concept. `ToolKind` = `rag/web/read/write/shell` only. No SSE lane field, no per-specialist grouping/telemetry UI. |
| G5 | **Git worktrees `/api/worktrees`** | **MISSING** | No endpoints, repository, or UI. No create/switch/prune, no branch/dirty/diff indicators. |
| G6 | **Agile sprint backlog `/api/agile/backlog`** | **MISSING** | Closest analog is the static 4-phase `BlueprintCard` (locally simulated). No epics/stories/sprints model, no backlog board, no backend sync. |
| G7 | **MCP Hub `/api/mcp/servers`** | **MISSING** | No server list/status UI, no enable/disable, no add/connect flow. |
| G8 | **Autonomous Orchestrator `/api/orchestrator/*`** | **MISSING** | No orchestrator run graph, node/task status, start/pause/stop, or task queue UI. |
| G9 | **`thinking` / `blueprint` / `file_written` SSE events** | **PARTIAL** | Variants exist in `agent_event.dart` but `SseEventParser.mapJsonToEvent` never produces them — real streams can't drive thinking text, server blueprints, or file-write highlighting. |
| G10 | **`model` / `stack` / `workspaceId` in request payload** | **PARTIAL** | Collected in the controller, dropped in `SseAgentRepository`. |
| G11 | **Dynamic model/stack catalog** | **MISSING** | Options are static in `shell_models.dart`; no catalog fetch with offline fallback. |
| G12 | **Cancel/timeout semantics for new routes** | **PARTIAL** | Cancel-token pattern exists for chat/health only; new endpoints must reuse it. |

---

## 4. Wave-by-Wave Execution Plan

Each wave must end green: `flutter pub get` (if deps changed) → `flutter analyze`
(0 issues) → `flutter test` → `flutter build macos --debug` when shell/native files
change. Endpoints/keys stay centralized in `api_endpoints.dart` with `TODO(confirm)`
markers until the backend schema is verified.

### Wave 0 — Contracts & Discovery (no UI)
- Confirm the new backend schema against `/api/project/*`, `/api/worktrees`,
  `/api/agile/backlog`, `/api/mcp/servers`, `/api/orchestrator/*`, and the `token`/
  `fastMode` SSE frame shapes.
- Extend `api_endpoints.dart` with all new paths/keys; add sealed `Failure`
  mappings for each; document request/response DTOs.

### Wave 1 — SSE + Streaming Core (unblocks everything)
- Parser: add `token` (incremental delta), `thinking`, `blueprint`, `file_written`
  handlers; keep `message` as a fallback full-reply.
- Send `{ sessionId, message, model, stack, workspaceId, fastMode }` in
  `SseAgentRepository.sendPrompt`.
- `ChatController`: render token deltas, coalesce thinking text, mount server
  blueprints and file-write highlights.
- UI: `fastMode` toggle in `SmartComposer`/Settings + streaming cadence polish.

### Wave 2 — Global Project Paths (G1, G10)
- `ProjectRepository` + `/api/project/*` wiring; register/select a global absolute
  path (NSOpenPanel via `file_selector`), replace name-keyed `workspaces/<name>`.
- UI: project switcher in the title bar / right panel; path-aware tree + inspector.

### Wave 3 — Model Router & Lanes (G3, G4, G11)
- `RemoteCatalogRepository` for models/stacks with offline fallback; default to
  `qwen2.5-coder:7b` local-first + `gemini-3.8-flash` cloud.
- Domain `AgentLane`/specialist model; map lane from SSE; add lane badge on
  assistant messages + a lane/activity grouping view.

### Wave 4 — Git Worktrees (G5)
- `WorktreeRepository` + models; a worktrees panel (list, create, switch, prune),
  branch/dirty/diff indicators wired to `/api/worktrees`.

### Wave 5 — Agile Sprint Backlog (G6)
- Backlog domain (epics → stories → sprint), a backlog board synchronized with the
  orchestrator; migrate `BlueprintCard` phase data to backend-driven state.

### Wave 6 — MCP Hub (G7)
- MCP server list/status UI with enable/disable + add/connect; health surfaced via
  the existing status-pill/toast patterns.

### Wave 7 — Autonomous Orchestrator (G8)
- Orchestrator run panel: start/pause/stop, live node/task graph, task queue, and
  event-to-`AgentEvent` mapping into the shared activity timeline.

### Cross-cutting (every wave)
- Reuse `WafaTheme` tokens; no hardcoded colors/spacing/radii/motion.
- Keep `domain/`/`presentation/` `dio`-free; every new endpoint returns
  `Either<Failure, T>` from `data/`.
- Bind `AgentCancellationToken` to every new long-running request/stream.
- Reuse shared kit (`WafaButton`, `WafaChip`, `WafaStatusPill`, `WafaToolBadge`,
  `WafaEmptyState`, `WafaSkeletonLine`, `WafaToastStack`, `WafaCodeBlock`).
- Preserve the 11 preview states; add deterministic presets for each new surface.
- Path-traversal guard on any new file path from AI/UI events.

---

## 5. Risks & Verification

| Risk | Mitigation |
|---|---|
| Unverified backend schema drift | Centralize in `api_endpoints.dart`; parse defensively; keep mock/mock-fallback behind a flag for tests. |
| SSE backpressure on `token` cadence | Incremental line parsing already in place; coalesce deltas before `setState`. |
| Long orchestrator/backlog payloads | `receiveTimeout` 5m; paginate; stream where possible. |
| New sandbox/path needs | Sandbox intentionally off; verify Finder/VS Code + NSOpenPanel still work in Debug & Release. |
| Regression of offline resilience | "Engine offline" + Retry must remain functional on every new screen. |

**Global acceptance gate per wave:** `flutter analyze` = 0 issues, `flutter test` all
green, `flutter build macos --debug` succeeds, and the four macOS shortcut groups
(`Cmd+N/K/B/\`, `Cmd+F`, `Cmd+Enter`, `Esc`, `Cmd+Shift+C/L`) remain intact.
