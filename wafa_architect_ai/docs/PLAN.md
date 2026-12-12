# Wafa Architect AI — Full-System Architecture Blueprint & Phased Roadmap

> **Document Role:** Master architecture specification — covers all 4 required deliverables:
> (1) Requirements Breakdown, (2) System & Risk Analysis, (3) Re-Architecture Blueprint,
> (4) Phased Implementation Roadmap.
>
> **Authored by:** Principal Solutions Architect analysis of `my-dream.md`, `BACKEND_API_SPEC.md`,
> `FLUTTER_UI_SPEC.md`, `AGENTS.md`, and 155-file codebase audit (2026-12-11).
>
> **Previous plan archived:** `app_documents/product_hardening_plan.md`
> (Product Hardening v1 — engine supervisor + provider discovery — still valid; phases 1–5 of that
> plan are absorbed into Milestones 1–2 below).
>
> **AGENTS.md §9 Gate:** This document IS the planning deliverable. No application code changes
> until the user explicitly approves the milestone(s) to execute.

---

## DELIVERABLE 1 — Complete Requirements Breakdown

### 1.1 Functional Requirements — Cross-Cutting

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| FR-01 | App launches with Supabase auth gate (optional, driven by backend `authGateEnabled`). | Local macOS: gate OFF → shell loads immediately. VPS/REQUIRE_AUTH: gate ON → email+password required; successful token stored in Keychain. |
| FR-02 | Multi-portal workspace switcher rendered post-login. | Switcher shows ≥4 portal tiles; selecting one navigates to that portal's root screen without full reload. |
| FR-03 | Node.js engine auto-spawned on first launch; supervised for crash-restart with backoff; SIGTERM on quit. | Stranger's Mac: open app → engine starts → `GET /api/health` 200 within 5 s; crash → auto-restart ≤3×; quit → no orphan on :3333. |
| FR-04 | Zero mock data in production code paths. | `grep -rn MockRepository lib/` returns 0 results outside `test/fakes/`. |
| FR-05 | All Dio calls bound to a `CancelToken`; `Esc` / Stop closes socket. | Sending Esc mid-stream: HTTP connection closes, no memory leak, UI returns to idle. |
| FR-06 | All colors, spacing, radii, typography from `WafaTheme` tokens. | `grep -rn "Color(0x" lib/` returns 0 results outside theme files. |
| FR-07 | WCAG AA contrast, visible focus rings, `Semantics` on icon buttons. | Flutter DevTools Inspector: 0 missing semantics labels on interactive widgets. |

---

### 1.2 Functional Requirements — Portal 1: Personal Productivity

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| FR-P1-01 | Google Workspace OAuth2 connection (Gmail, Docs, Sheets, Drive, Calendar, Keep). | Settings → Integrations: "Connect Google Workspace" → OAuth2 PKCE flow → token stored; disconnect clears token. |
| FR-P1-02 | AI chat interface reads connected Google data via MCP server. | Sending "What's on my calendar today?" returns a live-fetched summary (not static). |
| FR-P1-03 | Personal task/note creation from chat. | Sending "Create a note: X" → item appears in Google Keep or a local notes store. |
| FR-P1-04 | Daily digest card shown on portal entry. | Card shows unread email count, next 3 calendar events, recent Drive activity. |

---

### 1.3 Functional Requirements — Portal 2: Client Portal

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| FR-P2-01 | Add client (name, company, contact, folder path). | POST `/api/portfolio/projects` with `category: "Client"` → card appears in portfolio grid. |
| FR-P2-02 | Per-client project init (`project init`) scaffolds folder with selected stack. | `/init sanchay --stack flutter` → `GET /api/project/tree` returns new structure. |
| FR-P2-03 | Full-lifecycle dev work inside client context (Flutter, React Native, React, Next.js, Express, Deno, Hono, Supabase, Firebase, Appwrite). | Stack chip auto-detected via `GET /api/project/backend-info`; slash commands route to correct specialist. |
| FR-P2-04 | Client switching preserves session history per client. | Selecting client A → session drawer shows client A's sessions; switching to B → B's sessions. |

---

### 1.4 Functional Requirements — Portal 3: Production Portal

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| FR-P3-01 | Mirrors Client Portal workflow but filtered to `category: "Company"`. | Category filter chip "Company" shows only own production apps. |
| FR-P3-02 | Google Play Store release pipeline integrated. | `POST /api/flutter/release/prepare` → version bumped in `pubspec.yaml`, release notes generated, store checklist shown. |
| FR-P3-03 | App audit (size, deep-link, memory) accessible from portal. | One-click audit button → results rendered in inspector panel ≤30 s. |

---

### 1.5 Functional Requirements — Portal 4: Freelance Portal

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| FR-P4-01 | Upwork OAuth/API key connection. | Settings → Integrations: Upwork API key saved (never logged); disconnect clears key. |
| FR-P4-02 | Agent scans for matching jobs on demand or on schedule. | "Find jobs" → agent calls Upwork API (via MCP or direct), returns ranked list of matching jobs. |
| FR-P4-03 | Cover letter drafting for selected job. | Select job → "Draft cover letter" → agent generates tailored proposal using user's coding-style RAG. |
| FR-P4-04 | Cover letter export (copy to clipboard, save as .txt). | Export button copies or saves draft without sending. |

---

### 1.6 Functional Requirements — Agentic Harness & Chat Engine

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| FR-AH-01 | Sub-second SSE token streaming (Fast Mode). | First token arrives < 1 s for local Ollama; < 2 s for cloud providers on a typical connection. |
| FR-AH-02 | 11 specialist roles selectable per message via slash commands. | `/architect` prefix → `model_routed` SSE event shows `specialistRole: "architect"`; lane strip renders. |
| FR-AH-03 | Plan-Approval DAG before major autonomous edits. | `/plan` → `plan_approval_required` card in chat; "Approve & Run" → waves execute sequentially; "Reject" → no code changes. |
| FR-AH-04 | Human-in-the-Loop approval gate for destructive commands. | Agent attempts `delete_project_item` → `approval_required` card shown; user must Approve; Reject aborts. |
| FR-AH-05 | Git checkpoints with one-click rollback. | `git_create_checkpoint` badge shows commit hash; "Rollback Changes" → modal confirmation → `git_rollback_checkpoint` → diff cleared. |
| FR-AH-06 | Parallel Git worktrees per feature. | "New Feature Worktree" dialog → `POST /api/worktrees` → new directory; "Merge & Cleanup" → `POST /api/worktrees/merge` → branch merged. |
| FR-AH-07 | Agile Sprint Backlog queue. | Queue feature B while A runs → A completes → B auto-starts; Pause/Resume controls work. |
| FR-AH-08 | Kilo-style dynamic provider discovery. | Add Provider dialog → Discover → checklist of all models from provider's `/v1/models`; register selected → appear in top-bar selector and 11-role matrix. |
| FR-AH-09 | Background SDLC jobs non-blocking. | Trigger SDLC → chat remains interactive; job badge shows progress; log drawer available. |
| FR-AH-10 | Voice-to-prompt transcription. | Hold mic button → audio sent to `POST /api/voice/transcribe` → text inserted into composer. |
| FR-AH-11 | Slash command palette, @file mentions, multimodal attachments. | `/` opens palette; `@` opens file fuzzy search; drag-drop / Cmd+V paste screenshots into attachments array. |

---

### 1.7 Functional Requirements — Extensibility

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| FR-EXT-01 | MCP Server Hub: add, test, enable/disable, delete stdio + HTTP/SSE servers. | CRUD via settings MCP tab; "Test Connection" shows tool count; stack-matched servers auto-activate. |
| FR-EXT-02 | n8n webhook trigger support (via MCP or direct API). | Custom MCP server of type HTTP pointing to n8n webhook URL triggers workflow from chat. |
| FR-EXT-03 | 8-category Settings sidebar: General, Models, Roles, MCP, Budget, Rules, Flutter, Telemetry. | Each category renders its detail pane; all wired to live backend endpoints. |

---

### 1.8 Non-Functional Requirements

| ID | Requirement | Measurement |
|----|-------------|-------------|
| NFR-01 | First token latency ≤ 1 s (local Ollama), ≤ 2 s (cloud). | Measured via `token_usage` SSE `startedAt` → first `token` event delta. |
| NFR-02 | Scrolling at 60 FPS during active streaming. | Flutter DevTools Performance: 0 janky frames >16 ms during 1000-token stream. |
| NFR-03 | Zero `RenderFlex` overflows at 1200 × 800 minimum window size. | Resize to 1200 × 800: DevTools Inspector shows 0 overflow indicators. |
| NFR-04 | Bounded memory: no grow-without-bound message list. | Stream 500 messages → `flutter_memory_profiler` shows stable RSS (virtualized list). |
| NFR-05 | Path traversal guard: no file read/write outside active project root. | Test: AI event with `../../.env` path → canonicalize + reject; never reaches disk. |
| NFR-06 | Secret hygiene: API keys never in logs or console. | `grep -rn "print\|debugPrint" lib/` → 0 results logging auth tokens or env keys. |
| NFR-07 | Offline resilience: local workspace and sessions usable when engine offline. | Kill engine → workspace tree still loads from last-cached state; "Engine offline" banner shown. |
| NFR-08 | macOS Entitlements correct for sandbox=false + network + file access. | `codesign -dvvv Wafa\ Architect\ AI.app` shows `com.apple.security.app-sandbox = false`. |
| NFR-09 | `flutter analyze` 0 issues + all tests pass after every milestone. | CI gate: `flutter analyze && flutter test` both exit 0. |
| NFR-10 | Widget count ≤ 250 lines per file (prefer ≤ 150 for leaf widgets). | Pre-commit hook: `wc -l` check on `lib/` files. |

---

### 1.9 User Stories (Representative)

| Story | Portal | Priority |
|-------|--------|----------|
| "As Sajedul, I open the app cold and start coding without touching a terminal." | Cross | Critical |
| "As Sajedul, I add an OpenRouter provider, discover all 100+ models, and pin 3 to roles — no restart." | Cross | Critical |
| "As Sajedul, I say `/plan build a subscription screen` and review the wave plan before a single file is touched." | Chat | High |
| "As Sajedul, I queue 'Signup flow' while 'Login flow' is building; it auto-starts when Login finishes." | Chat | High |
| "As Sajedul, I open Gmail from the Productivity Portal and ask the AI to summarize today's emails." | P1 | High |
| "As Sajedul, I add a client, init a Flutter repo, and hand it off to the SDLC pipeline." | P2 | High |
| "As a stranger downloading the app, I open it, see Ollama auto-detected, and send my first message in < 2 min." | Onboarding | Critical |

---

## DELIVERABLE 2 — System & Risk Analysis

### 2.1 Architectural Trade-offs

| Decision | Chosen Approach | Alternative | Trade-off |
|----------|-----------------|-------------|-----------|
| Engine spawn: system Node vs bundled | Phase 1a system Node → Phase 1b bundled | Require pre-installed Node | System Node: faster to ship, requires Node on PATH. Bundled: zero-dependency install, +50–80 MB app size. |
| Auth gate: optional Supabase vs always-on | Optional (backend `authGateEnabled` flag) | Always require login | Optional preserves local-only use; VPS/team mode flips it on without recompile. |
| State management: Riverpod `NotifierProvider` | Chosen (existing) | BLoC, setState | Riverpod gives compile-time safety, testability, no `BuildContext` drilling. |
| SSE parsing: Dio stream vs `http` EventSource | Dio `ResponseType.stream` (existing) | `eventsource` package | Dio gives `CancelToken` for immediate socket close; `eventsource` lacks cancel semantics. |
| Portal switcher: single router vs nested navigators | Nested navigators per portal with GoRouter shell | Single flat route tree | Nested preserves each portal's navigation stack independently; GoRouter `ShellRoute` handles deep links. |
| Multi-portal state isolation | Separate Riverpod providers scoped to portal | Shared global state | Prevents cross-portal data leakage; each portal's `SessionsController` has its own `family` key. |

---

### 2.2 Security & Auth Risk Analysis

| Risk | Severity | Mitigation |
|------|----------|------------|
| **R-SEC-01** API keys stored in `~/.wafa-architect/models.json` without file permissions hardening. | High | Backend Phase 0: set `0600` on file creation; audit `model-router.ts`; add key-deletion on model remove. |
| **R-SEC-02** Supabase access token stored in Keychain but also mirrored to `SharedPreferences` on some fallback paths. | High | Audit `AuthTokenStore`: ensure token only in Keychain (`flutter_secure_storage`); remove any `prefs` token mirror. |
| **R-SEC-03** Path traversal via AI `fileWritten` events with `../` escapes. | Critical | Existing guard in `workspace_controller.dart` must be extended to Portal 2/3 project contexts; add unit test. |
| **R-SEC-04** `Authorization: Bearer <token>` header logged by Dio interceptors. | High | `AuthHeaderInterceptor` already avoids logging; ensure all `DioClient` interceptors use `LogInterceptor(requestHeader: false)`. |
| **R-SEC-05** Upwork API key (Portal 4) stored in backend `models.json` alongside model keys. | High | Store in a separate `~/.wafa-architect/integrations.json` with same `0600` rule; never echo in logs. |
| **R-SEC-06** Google OAuth2 tokens (Portal 1) stored insecurely. | Critical | Use macOS Keychain via `flutter_secure_storage`; refresh tokens server-side only; never send raw token to AI context. |
| **R-SEC-07** Engine child-process inherits full parent environment (may expose secrets). | Medium | Explicitly whitelist env vars passed to `Process.start`; scrub `SUPABASE_ANON_KEY`, OAuth tokens from child env. |
| **R-SEC-08** `sandbox = false` required for `Process.start` + arbitrary folder access. | Accepted | Document in release notes; Developer ID distribution (not MAS) is the only viable path; notarization still required. |

---

### 2.3 Google Workspace & Upwork Integration Risks

| Risk | Mitigation |
|------|------------|
| **R-INT-01** Google OAuth2 PKCE requires a redirect URI. macOS desktop has no browser callback. | Use `url_launcher` to open browser → localhost loopback server (`dart:io HttpServer`) captures the code → exchanges for token. Alternative: ASWebAuthenticationSession via platform channel (more reliable on macOS). |
| **R-INT-02** Google API rate limits (Gmail: 1 B units/day; Drive: 1000 req/100 s per user). | Cache responses with TTL (60 s for email count, 5 min for calendar); never send raw email bodies to AI without user consent per prompt. |
| **R-INT-03** Google Workspace scopes require OAuth consent screen verification for sensitive scopes (gmail.readonly). | Use incremental authorization; request only the scopes needed for the current action; clearly communicate scope to user in consent dialog. |
| **R-INT-04** Upwork's official API requires OAuth2 and app review for production usage. | Phase: use unofficial RSS feeds or Upwork's search API (unauthenticated) for job discovery in MVP; add full OAuth in v2. |
| **R-INT-05** n8n webhook URLs expose automation triggers without auth. | Require HMAC signature header when configuring n8n MCP server; never store webhook URLs in AI context. |

---

### 2.4 SSE & State Synchronization Edge Cases

| Edge Case | Current Handling | Required Fix |
|-----------|-----------------|--------------|
| **E-SSE-01** `token` frame arrives after final `message` frame (network reorder). | Not handled — message overwrites accumulated tokens. | Existing: `if (currentAssistantText.isEmpty) assign message`. Verify this guard is in `agent_event_handlers.dart`. |
| **E-SSE-02** Stream drops mid-word (network interruption). | Shows partial text, no retry. | Add `CancelToken` auto-retry with exponential backoff (max 2 retries); surface "Connection interrupted — Retry" action. |
| **E-SSE-03** `project_changed` event arrives but portal context differs. | May update wrong portal's `activeProjectPath`. | Route `project_changed` through `WorkspaceController.family(portalId)` keyed on active portal. |
| **E-SSE-04** `plan_approval_required` arrives while another plan is pending. | Undefined — second card may overlay first. | Queue approval cards in `OrchestratorController`; show banner count badge when multiple pending. |
| **E-SSE-05** `guardrail_triggered` with `rule: protected_path` while user watches. | Safety chip in timeline. | Also block UI send button for 1 s and show toast: "Agent halted: protected path". |
| **E-SSE-06** Ollama cold-start: first token arrives after 5+ seconds. | Spinner only. | Show "Warming up local model…" status chip; keep send button disabled; don't surface as an error. |

---

### 2.5 Performance Bottlenecks

| Risk | Location | Solution |
|------|----------|----------|
| **P-01** `MessageTimeline` rebuilds entire list on each token frame. | `chat_canvas.dart` | Use `ListView.builder` with `AutomaticKeepAlive`; only the bottom-most streaming bubble holds `setState`. |
| **P-02** `ProjectFileTree` re-fetches on every SSE event. | `workspace_controller.dart` | Only refresh on `project_changed` and `fileWritten` events; debounce 500 ms. |
| **P-03** Settings screen fetches 8 endpoints on mount simultaneously. | `settings_screen.dart` | Lazy-load per category; only fire fetch when category tab is selected. |
| **P-04** `flutter_markdown` renders large assistant messages blocking UI thread. | `message_widgets.dart` | Render markdown in an `Isolate` for messages > 2000 chars; show skeleton during parse. |
| **P-05** Large project file trees (10 000+ files) in `WorkspaceController` freeze scroll. | `workspace_controller.dart` | Implement virtual tree with expand-on-demand; never load full tree into a flat list. |
| **P-06** `re_highlight` syntax highlighting blocks main isolate. | `wafa_code_block.dart` | Move highlighting to background isolate via `compute()`; show unstyled text while computing. |

---

## DELIVERABLE 3 — Re-Architecture Blueprint

### 3.1 System Layers

```
┌─────────────────────────────────────────────────────────────────────┐
│                    macOS Flutter Desktop Client                     │
│                                                                     │
│  PRESENTATION  ←  APPLICATION  ←  DOMAIN  ←  DATA                 │
│  (Widgets/        (Riverpod       (Sealed      (Dio repositories,   │
│   Screens)         Notifiers)      Entities,    dart:io, prefs)     │
│                                    Failures)                        │
│  Portal Router ──► Portal Shell ──► Portal Features                │
│    GoRouter          ShellRoute       (per portal namespace)        │
│                                                                     │
│  core/network/   core/theme/   core/widgets/   core/error/         │
└────────────────────────┬────────────────────────────────────────────┘
                         │  HTTP + SSE (Dio, localhost)
                         │  Process.start (engine supervisor)
┌────────────────────────▼────────────────────────────────────────────┐
│          Node.js / TypeScript Orchestration Engine :3333           │
│                                                                     │
│  health  chat  models  roles  project  portfolio  sessions          │
│  agile   orchestrator  worktrees  mcp  budget  flutter  brain       │
│  blueprints  approvals  voice  jobs  analytics  commands  rag       │
│                                                                     │
│  LangGraph Supervisor → 11 Specialist Agents                       │
│  Supabase (chat history + vector RAG)                              │
│  Ollama local (:11434) + 3rd-party providers (OpenRouter, Gemini…) │
└─────────────────────────────────────────────────────────────────────┘
```

---

### 3.2 Multi-Portal Module Structure

```
lib/
├── core/
│   ├── error/        either.dart  failures.dart
│   ├── network/      api_endpoints.dart  dio_client.dart
│   │                 cancel_token_binder.dart  json_parsing.dart
│   ├── theme/        wafa_colors.dart  wafa_metrics.dart
│   │                 wafa_typography.dart  wafa_theme.dart
│   ├── utils/        posix_path.dart  macos_actions.dart
│   │                 date_buckets.dart  code_highlighter.dart
│   ├── platform/     directory_picker.dart
│   └── widgets/      [shared kit — WafaButton, WafaChip, etc.]
│
├── features/
│   ├── auth/         ← Supabase gate (existing, complete)
│   │   data/         auth_config.dart  auth_token_store.dart  auth_gate_probe.dart
│   │   application/  auth_controller.dart
│   │   presentation/ auth_gate.dart  login_screen.dart
│   │
│   ├── portal/                                        ← NEW FEATURE
│   │   domain/       portal_models.dart               (Portal entity, PortalKind enum)
│   │   application/  portal_controller.dart           (active portal, switcher state)
│   │   presentation/ portal_switcher_screen.dart      (post-login portal grid)
│   │                 portal_shell.dart                (ShellRoute wrapper per portal)
│   │
│   ├── productivity/                                  ← NEW FEATURE (Portal 1)
│   │   domain/       google_workspace_models.dart  workspace_auth_repository.dart
│   │   data/         google_oauth_service.dart  google_workspace_repository.dart
│   │   application/  productivity_controller.dart
│   │   presentation/ productivity_screen.dart  daily_digest_card.dart
│   │
│   ├── freelance/                                     ← NEW FEATURE (Portal 4)
│   │   domain/       upwork_job_models.dart  upwork_repository.dart
│   │   data/         upwork_api_repository.dart
│   │   application/  freelance_controller.dart
│   │   presentation/ freelance_screen.dart  job_card.dart  cover_letter_panel.dart
│   │
│   ├── engine/       ← existing; add supervisor
│   │   domain/       agent_repository.dart  model_router_repository.dart
│   │                 engine_supervisor.dart             ← NEW (supervisor interface)
│   │   data/         sse_agent_repository.dart  sse_event_parser.dart
│   │                 remote_model_router_repository.dart
│   │                 process_engine_supervisor.dart     ← NEW (Process.start)
│   │   application/  engine_controller.dart  model_router_controller.dart
│   │                 engine_supervisor_controller.dart  ← NEW
│   │
│   ├── chat/         ← existing (complete)
│   ├── sessions/     ← existing (complete)
│   ├── workspace/    ← existing (complete; extend for portal scoping)
│   ├── agile/        ← existing (complete)
│   ├── orchestrator/ ← existing (complete)
│   ├── mcp/          ← existing (complete)
│   ├── settings_tools/ ← existing (complete)
│   └── shell/        ← existing (extend for portal nav + provider discovery)
│       presentation/  add_provider_dialog.dart         ← NEW (Kilo-style)
│                      provider_models_explorer_dialog.dart ← existing, enhance
│                      portal_nav_rail.dart             ← NEW
│
└── main.dart
```

---

### 3.3 Portal Router — GoRouter ShellRoute Design

```
GoRouter
  /auth                     ← AuthGate (existing)
  /portal                   ← PortalSwitcherScreen (NEW — post-login grid)
  /portal/productivity      ← ShellRoute → ProductivityScreen
  /portal/client            ← ShellRoute → ClientPortalScreen (= existing Shell with category filter)
  /portal/production        ← ShellRoute → ProductionPortalScreen (= existing Shell with Company filter)
  /portal/freelance         ← ShellRoute → FreelanceScreen
  /settings                 ← SettingsScreen (existing, Cmd+,)
```

Each `ShellRoute` wraps the **existing** three-pane shell (`left drawer + center canvas + right inspector`) but initialises `SessionsController`, `WorkspaceController`, and `EngineController` with a `family(portalId)` key so their state is fully isolated.

---

### 3.4 Engine Supervisor — Sealed State Machine

```
sealed class EngineSupervisorState
  ├── Stopped       — user-killed or never started
  ├── Probing       — checking if :3333 is already up (1500 ms timeout)
  ├── Starting      — Process.start() issued; waiting for health 200
  ├── Running(pid)  — healthy; EngineController polls health every 10 s
  ├── Restarting(attempt) — crash detected; exponential backoff (2^n × 1 s, max 30 s)
  └── Failed(reason) — 3 restarts exhausted or no Node on PATH
```

```
ProcessEngineSupervisor.spawn():
  1. GET /api/health with 1500 ms timeout
     → 200: adopt (state = Running); skip spawn
     → error: check node/npx on PATH
        → not found: state = Failed("Node.js not found on PATH")
        → found: Process.start(node, [dist/server.js], workingDir, env)
  2. Poll GET /api/health every 500 ms (max 10 s)
     → 200: state = Running(pid)
     → timeout: state = Failed("Engine did not start within 10 s")
  3. stdout/stderr → ~/Library/Logs/WafaArchitectAI/engine.log
  4. On crash signal: state = Restarting; exponential backoff → spawn()
  5. On app quit: process.kill(ProcessSignal.sigterm) → 2 s → SIGKILL
```

---

### 3.5 SSE Event Contract (Complete)

All SSE frames use envelope `data: {"type": "<type>", "data": <payload>}\n\n`.

| type | data payload | Flutter action |
|------|-------------|----------------|
| `token` / `chunk` / `delta` | `String` delta | Append to `currentAssistantText`; rebuild streaming bubble. |
| `message` | `String` full Markdown | Only assign if `currentAssistantText.isEmpty` (dedup guard). |
| `done` | `{activeProjectPath}` | Finalize message; refresh workspace tree; clear `CancelToken`. |
| `tool_start` | `{name, args}` | Insert `ToolActivity(status: running)` badge in timeline. |
| `tool_end` | `{name}` | Update matching `ToolActivity` to `done`; collapse if N tools used → "Used N tools in Xs". |
| `agent_progress` | `{role, status}` | Update lane strip for that role with status text. |
| `model_routed` | `{id, label, modelName, tier, specialistRole, reasoningEffort, instantMode?}` | Show model pill in message header; ⚡ badge if `instantMode: true`. |
| `command_routed` | `{command, specialistRole, resolvedMentions, attachmentCount}` | Show active mode badge in message header. |
| `project_changed` | `{activeProjectPath}` | Update `WorkspaceController.family(portalId)` → re-fetch tree. |
| `token_usage` | `{modelId, modelName, inputTokens, outputTokens, totalTokens, estimatedCostUsd}` | Update per-message token micro-pill + cumulative counter. |
| `fallback_triggered` | `{fromModel, toModel, reason}` | Toast notification; update budget page fallback log. |
| `approval_required` | `{approvalId, actionType, target, reason}` | Render interactive Approve/Reject card in timeline. |
| `plan_approval_required` | `{planId, projectPath, goal, summary, waves, estimatedCostUsd}` | Render BlueprintCard with wave DAG; Approve & Run → `POST /api/orchestrator/plans/:id/approve`. |
| `handoff_triggered` | `{planId, fromTaskId, fromRole, toTaskId, toRole, contextSummary}` | Render handoff connector chip: `fromRole → toRole • Handoff Contract Passed`. |
| `guardrail_triggered` | `{rule, detail}` | Safety chip/banner; block send button 1 s; toast explaining halt. |
| `error` | `String` message | Render error chip; expose expandable detail; show Retry button. |

---

### 3.6 Clean Architecture Layer Contract (invariants)

```
presentation/  — imports only application/ and core/widgets/; NEVER dio or domain DTOs
application/   — imports only domain/ and core/error/; owns Riverpod providers
domain/        — pure Dart; no Flutter, no Dio, no JSON; sealed entities + repository interfaces
data/          — imports domain/ + core/network/; maps DioException → Failure; maps JSON → entities
core/network/  — Dio config, ApiEndpoints constants, interceptors
```

**Violations (checked via `flutter analyze` custom lint rules or simple grep gate):**
- No `import 'package:dio/dio.dart'` in `domain/` or `presentation/` files.
- No `Color(0x...)` or hardcoded spacing values outside `core/theme/`.
- No `print()` / `debugPrint()` with API keys or file contents.

---

### 3.7 Key API Contract Additions (new endpoints required)

| Endpoint | Purpose | Portal |
|----------|---------|--------|
| `POST /api/models/discover` | Fetch all models from a provider's `/v1/models` endpoint server-side. | Cross |
| `GET /api/integrations` | List connected integrations (Google, Upwork, n8n). | Cross |
| `POST /api/integrations/google/oauth/start` | Initiate Google OAuth2 PKCE flow; return auth URL. | P1 |
| `GET /api/integrations/google/callback?code=…` | Exchange code for tokens; store in backend Keychain/file. | P1 |
| `DELETE /api/integrations/google` | Revoke Google tokens. | P1 |
| `GET /api/integrations/google/digest` | Return daily digest (email count, calendar, Drive activity). | P1 |
| `POST /api/integrations/upwork/key` | Save Upwork API key; validate with ping. | P4 |
| `GET /api/integrations/upwork/jobs?q=flutter` | Search matching freelance jobs. | P4 |
| `POST /api/integrations/upwork/cover-letter` | Draft cover letter for a job via AI. | P4 |

---

## DELIVERABLE 4 — Phased Implementation Roadmap

### Overview

```
Milestone 0  — Contract Freeze & Live Baseline         (1–2 days, no new code)
Milestone 1  — Engine Supervisor + Provider Discovery  (3–5 days, 2 new features)
Milestone 2  — Streaming & Core Journey Hardening      (2–3 days, fixes only)
Milestone 3  — Portal Shell & Router                   (3–4 days, portal nav)
Milestone 4  — Portal 1: Personal Productivity         (5–7 days)
Milestone 5  — Portal 4: Freelance                     (3–5 days)
Milestone 6  — Portal 2 & 3: Client & Production       (2–3 days, mostly filters)
Milestone 7  — Beta Packaging & Notarization           (2–3 days)
Milestone 8  — Post-v1: Windows/Linux, Cloud/Team      (scope TBD)
```

Each milestone ends with a **verification gate** (see §4.9). No milestone starts until the previous gate passes.

---

### Milestone 0 — Contract Freeze & Live Baseline

**Goal:** Confirm every Flutter `ApiEndpoints` constant matches the live backend response schema. Record any mismatches in `docs/api_contract_audit.md`. Fix mismatches only — no new features.

**Steps:**
1. Start backend: `cd ~/Developer/Company/wafa-architect-ai && npx tsx src/server.ts`
2. Run `flutter pub run build_runner build` (if any codegen).
3. Curl each endpoint group and compare against `api_endpoints.dart` constants.
4. Candidates known to be risky:
   - `DELETE /api/agents/roles/all` vs. `DELETE /api/agents/roles/:role` with `:role = all`
   - Chat request body key `"activeProjectPath"` vs. `"projectPath"` drift
   - `token_usage` event key casing
5. Write `docs/api_contract_audit.md` with pass/fail table.
6. Apply only the minimal fixes found.

**Verification gate:**
- `flutter analyze` → 0 issues
- `flutter test` → all pass
- Manual: `GET /api/health`, `GET /api/models`, `GET /api/agents/roles`, `GET /api/commands` all return 200

---

### Milestone 1 — Engine Supervisor + Provider Discovery

**Corresponds to:** Product Hardening Plan Phase 1 (Gap A) + Phase 2 (Gap B).

**New files:**
```
lib/features/engine/domain/engine_supervisor.dart
lib/features/engine/data/process_engine_supervisor.dart
lib/features/engine/application/engine_supervisor_controller.dart
lib/features/shell/presentation/add_provider_dialog.dart  (Kilo-style)
test/engine_supervisor_test.dart
test/provider_discovery_test.dart
```

**Backend (~/Developer/Company/wafa-architect-ai):**
```
src/services/model-discovery.ts
src/routes/models.routes.ts  → add POST /api/models/discover
```

**Updated files (Flutter):**
- `lib/core/network/api_endpoints.dart` — add `modelsDiscover`
- `lib/features/engine/domain/model_router_repository.dart` — add `discoverProviderModels`
- `lib/features/engine/data/remote_model_router_repository.dart` — implement discovery call
- `lib/features/engine/application/model_router_controller.dart` — discovery state
- `lib/features/shell/presentation/settings_models_section.dart` — replace single-model form with Add Provider dialog
- `lib/features/shell/presentation/settings_general_section.dart` — wire Auto-Start toggle to supervisor
- `lib/features/engine/application/engine_controller.dart` — consume supervisor state

**Sub-phase 1a:** Spawn with system Node (`node dist/server.js`).
**Sub-phase 1b (Milestone 7):** Bundle Node runtime inside `.app/Contents/Resources`.

**Verification gate:**
- Fresh launch (engine not running) → engine auto-starts → health online in TitleBar
- Kill engine → auto-restart with backoff → health recovers
- Quit app → no orphan process on :3333
- Add OpenRouter provider → Discover → see all models → register 2 → appear in top-bar + roles matrix
- Test ping each registered model → "Connected" or "Failed" shown correctly
- `flutter analyze` 0 / `flutter test` all pass

---

### Milestone 2 — Streaming & Core Journey Hardening

**Goal:** End-to-end live verification of all existing SSE journeys; fix contract breaks only.

**Checklist:**
- Plain prompt → first token < 1 s (local Ollama), no duplicate text when `message` event arrives
- `fastMode: true` / `/fast` → ⚡ Instant badge shows; response < 0.5 s start
- Esc/Stop → `CancelToken.cancel()` → HTTP socket closes; UI returns to idle
- `/plan` on a real project → `plan_approval_required` card → Approve → wave lanes + handoff chips render
- Destructive action → `approval_required` card → Approve/Reject works
- `fallback_triggered` → toast appears; budget page reflects fallback order
- `guardrail_triggered` → safety chip + 1 s send block
- Worktree create → edit file → merge & cleanup → branch merged cleanly
- Queue 2 backlog stories → pause queue → resume → stories execute sequentially

**New files:**
- `test/live_contract_test.dart` (gated by `WAFA_E2E=1`)

**Updated files (fix-only):**
- Wherever SSE event key mismatches found in Milestone 0 audit
- `lib/features/chat/application/agent_event_handlers.dart` — verify token dedup guard

**Verification gate:**
- All above checklist items pass on live backend
- `flutter analyze` 0 / `flutter test` all pass (including live tests with `WAFA_E2E=1`)

---

### Milestone 3 — Portal Shell & Router

**Goal:** Add GoRouter `ShellRoute` multi-portal navigation. The existing three-pane shell becomes the default "Client" portal; new portal entry points are added.

**New files:**
```
lib/features/portal/domain/portal_models.dart
lib/features/portal/application/portal_controller.dart
lib/features/portal/presentation/portal_switcher_screen.dart
lib/features/portal/presentation/portal_shell.dart
lib/features/shell/presentation/portal_nav_rail.dart
```

**Updated files:**
- `lib/main.dart` — configure GoRouter with `ShellRoute` for each portal
- `lib/features/auth/presentation/auth_gate.dart` — navigate to `/portal` on sign-in success
- `lib/features/sessions/application/sessions_controller.dart` — scope to `family(portalId)`
- `lib/features/workspace/application/workspace_controller.dart` — scope to `family(portalId)`

**Portal switcher UX:**
```
┌──────────────────────────────────────────────────────┐
│  Wafa Architect AI                   [Settings] [User]│
├──────────────────────────────────────────────────────┤
│                                                      │
│  ┌─────────────┐  ┌─────────────┐                   │
│  │ 🧑‍💻 Personal  │  │ 👥 Client    │                   │
│  │ Productivity│  │  Portal     │                   │
│  └─────────────┘  └─────────────┘                   │
│                                                      │
│  ┌─────────────┐  ┌─────────────┐                   │
│  │ 🚀 Production│  │ 💼 Freelance │                   │
│  │   Portal    │  │  Portal     │                   │
│  └─────────────┘  └─────────────┘                   │
│                                                      │
└──────────────────────────────────────────────────────┘
```

**Verification gate:**
- Select each portal → navigates; back → returns to switcher
- Each portal has isolated session drawer (empty on first open)
- `flutter analyze` 0 / `flutter test` all pass

---

### Milestone 4 — Portal 1: Personal Productivity

**New files:**
```
lib/features/productivity/domain/google_workspace_models.dart
lib/features/productivity/domain/workspace_auth_repository.dart
lib/features/productivity/data/google_oauth_service.dart
lib/features/productivity/data/google_workspace_repository.dart
lib/features/productivity/application/productivity_controller.dart
lib/features/productivity/presentation/productivity_screen.dart
lib/features/productivity/presentation/daily_digest_card.dart
lib/features/productivity/presentation/google_connect_card.dart
```

**Backend:**
```
src/routes/integrations.routes.ts
src/services/google-workspace.service.ts
```

**Core OAuth2 flow (macOS PKCE loopback):**
```
1. User taps "Connect Google Workspace"
2. Flutter: POST /api/integrations/google/oauth/start → {authUrl, state}
3. Flutter: url_launcher opens authUrl in default browser
4. Flutter: dart:io HttpServer on localhost:random_port waits for redirect
5. Browser: Google redirects to http://localhost:<port>/callback?code=…
6. Flutter: captures code → POST /api/integrations/google/callback?code=… → {ok: true}
7. Backend: exchanges code for access+refresh tokens, stores in ~/.wafa-architect/google.json (0600)
8. Flutter: navigates to productivity home; daily digest loads
```

**Daily digest data sources:**
- Gmail: unread count + 5 recent subjects (gmail.readonly scope)
- Calendar: next 3 events (calendar.readonly scope)
- Drive: 5 recently modified files (drive.readonly.metadata scope)

**Verification gate:**
- Google connect flow completes on macOS (browser opens, callback captured, token stored)
- Daily digest card shows live data
- AI chat in productivity portal can answer "What's on my calendar?" using Google Calendar data
- Disconnect clears all tokens from backend storage
- `flutter analyze` 0 / `flutter test` all pass

---

### Milestone 5 — Portal 4: Freelance

**New files:**
```
lib/features/freelance/domain/upwork_job_models.dart
lib/features/freelance/domain/upwork_repository.dart
lib/features/freelance/data/upwork_api_repository.dart
lib/features/freelance/application/freelance_controller.dart
lib/features/freelance/presentation/freelance_screen.dart
lib/features/freelance/presentation/job_card.dart
lib/features/freelance/presentation/cover_letter_panel.dart
```

**Backend:**
```
src/routes/integrations.routes.ts  → add Upwork routes
src/services/upwork.service.ts
```

**MVP scope (v1):** Upwork RSS/search API (unauthenticated) for job discovery; API key for cover letter context. Full OAuth2 is v2.

**Cover letter generation flow:**
```
1. User: select job card → "Draft Cover Letter"
2. POST /api/integrations/upwork/cover-letter {jobTitle, jobDescription, userStack, codingStyleContext}
3. Backend: calls AI with coding-style RAG context + job details
4. SSE stream → cover letter rendered in panel
5. User: copy to clipboard or save as .txt
```

**Verification gate:**
- Job search returns live results (or realistic cached stub if Upwork API changes)
- Cover letter generation streams correctly via SSE
- Copy/save actions work
- `flutter analyze` 0 / `flutter test` all pass

---

### Milestone 6 — Portal 2 (Client) & Portal 3 (Production)

**Goal:** These portals are essentially the existing three-pane shell pre-filtered by portfolio category. Minimal new code required.

**Changes:**
- `ClientPortalScreen` → renders existing shell with `GET /api/portfolio/projects?category=Client` pre-selected
- `ProductionPortalScreen` → same with `category=Company`
- Google Play Store release button surfaced in Production portal title bar
- `+ Add Client` quick action in Client portal opens `AddProjectModal` with `category: "Client"` pre-filled

**Verification gate:**
- Client portal shows only Client projects; Production portal shows only Company projects
- Adding a project in each portal correctly sets category
- Release pipeline accessible from Production portal
- `flutter analyze` 0 / `flutter test` all pass

---

### Milestone 7 — Beta Packaging & Notarization

**Goal:** Distributable notarized DMG for Developer ID distribution.

**Steps:**
1. Backend production build: `npm run build` → `dist/server.js`
2. Bundle Node runtime: download `node-v22-darwin-arm64.tar.gz`; extract to `wafa_architect_ai/macos/Runner/Resources/node/`; add to Xcode's "Copy Bundle Resources"
3. Update `ProcessEngineSupervisor` to use bundled Node path: `{appDir}/Resources/node/bin/node`
4. `flutter build macos --release`
5. `codesign --deep --force --verify --verbose --sign "Developer ID Application: Wafa Tech Lab (TEAMID)" Wafa\ Architect\ AI.app`
6. `xcrun notarytool submit Wafa\ Architect\ AI.app.zip --apple-id ... --team-id ...`
7. `xcrun stapler staple Wafa\ Architect\ AI.app`
8. `create-dmg` → `WafaArchitectAI-1.0.0-beta.dmg`

**First-run screen:**
- Detect Ollama: `GET /api/models/ollama/local` → if `ollamaRunning: false`, show card with install link
- Trigger optional warm-up: `POST http://localhost:11434/api/generate {"model": "qwen2.5-coder:7b", "keep_alive": "30m"}`

**Verification gate:**
- DMG mounts; app opens with Gatekeeper approval
- Stranger's Mac (no Node, no Ollama): engine fails gracefully with "Engine offline" + install guidance
- Stranger's Mac (with Ollama): first message streams within 10 s of first open
- `flutter analyze` 0 / `flutter test` all pass

---

### Milestone 8 — Post-v1 (Out of Scope for Now)

| Feature | Notes |
|---------|-------|
| Windows / Linux support | Requires `window_manager` cross-platform testing; engine spawn with `.exe` |
| Cloud/team mode | Multi-user Supabase backend; shared session history |
| Mac App Store distribution | Requires sandbox=true; incompatible with `Process.start`; needs XPC service |
| MCP/Brain/Flutter-Tools depth | Current wiring already covers API surface; deepen UX only |
| n8n full integration | Webhook signing, visual workflow builder link |
| OpenClaw integration | Pending OpenClaw API availability |

---

### 4.9 Per-Milestone Verification Gate Checklist

Run after every milestone before starting the next:

```bash
# 1. Static analysis
cd wafa_architect_ai
flutter analyze            # must report 0 issues

# 2. Unit + widget tests
flutter test               # all pass

# 3. Zero-mock audit
grep -rn "MockRepository\|MockAgentRepository\|MockWorkspaceRepository" lib/
# → 0 results (test/fakes exempt)

# 4. Zero hardcoded colors
grep -rn "Color(0x\|Colors\." lib/ --include="*.dart" | grep -v "theme\|test"
# → 0 results outside core/theme/

# 5. No Dio in domain/presentation
grep -rn "package:dio" lib/features/*/domain lib/features/*/presentation
# → 0 results

# 6. No print leaks
grep -rn "^  print\|^ print\|  debugPrint" lib/ --include="*.dart"
# → 0 results (avoid_print lint already catches this)

# 7. Build check (after shell/native changes)
flutter build macos --debug
```

---

## Appendix A: ASCII Data Flow — Full Chat Turn

```
User types prompt + @file mentions + attachment
         │
         ▼
  SmartComposer.onSend()
    → ChatController.sendPrompt(
        sessionId, message, activeProjectPath,
        fastMode, mentions, attachments
      )
         │
         ▼
  SseAgentRepository.streamPrompt()
    → Dio POST /api/chat/stream
       body: {sessionId, message, activeProjectPath, fastMode?, modelId?,
              mentions[], attachments[]}
       Accept: text/event-stream
         │
         ▼ SSE frames arrive
  SseEventParser.parse(line)
         │
         ├─ token/chunk/delta → ChatController._appendToken()
         │                        → MessageTimeline rebuilds bottom bubble
         │
         ├─ tool_start/end   → ChatController._handleToolActivity()
         │                        → ActivityTimeline badge update
         │
         ├─ agent_progress   → ChatController._handleAgentProgress()
         │                        → AgentLaneStrip update
         │
         ├─ model_routed     → ChatController._handleModelRouted()
         │                        → MessageRoutePills update
         │
         ├─ plan_approval_   → ChatController._handlePlanApproval()
         │  required              → BlueprintCard inserted into timeline
         │
         ├─ approval_required → ChatController._handleApprovalRequired()
         │                        → Approve/Reject card inserted
         │
         ├─ project_changed  → WorkspaceController.family(portalId).refresh()
         │
         ├─ token_usage      → TelemetryController.recordUsage()
         │                        → micro-pill under message
         │
         └─ done             → ChatController._finalizeMessage()
                                  → CancelToken.cancel() cleared
                                  → WorkspaceController refresh if fileWritten
```

---

## Appendix B: Risk Register Summary

| ID | Description | Severity | Owner |
|----|-------------|----------|-------|
| R-SEC-01 | models.json missing 0600 permissions | High | Backend Milestone 0 |
| R-SEC-02 | Auth token Keychain/prefs mirror | High | Flutter Milestone 0 |
| R-SEC-03 | Path traversal via AI file events | Critical | Flutter Milestone 2 |
| R-SEC-04 | Dio interceptor logs headers | High | Flutter Milestone 0 |
| R-SEC-05 | Upwork API key storage | High | Flutter Milestone 5 |
| R-SEC-06 | Google OAuth2 token storage | Critical | Flutter Milestone 4 |
| R-INT-01 | Google OAuth2 macOS callback | Medium | Flutter Milestone 4 |
| R-INT-04 | Upwork API requires OAuth2 review | Medium | Deferred to v2 |
| E-SSE-02 | Stream drops mid-word | Medium | Flutter Milestone 2 |
| P-01 | MessageTimeline full-list rebuilds | High | Flutter Milestone 2 |
| P-04 | flutter_markdown blocks UI thread | Medium | Flutter Milestone 2 |

---

## Next Steps

This document is the planning gate deliverable per AGENTS.md §9. Before any code changes:

1. **Review and approve** the milestone scope and ordering.
2. **Confirm decisions** carried forward from Product Hardening plan §7:
   - Node bundling: 1a system Node now → 1b bundled in Milestone 7?
   - Distribution: Developer ID DMG (recommended) vs local-only?
   - Backend canonical repo: `~/Developer/Company/wafa-architect-ai` confirmed?
3. **Confirm portal priority:** Milestones 4–6 order above (Productivity → Freelance → Client/Production). Swap if Freelance should come after Client/Production.
4. **Google Workspace scopes:** Confirm acceptable scopes for MVP (readonly email/calendar/drive vs full write access).
5. **Upwork MVP:** Confirm RSS/unauthenticated search is acceptable for v1 Freelance portal.

After approval → Milestone 0 begins immediately.
