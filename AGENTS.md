# AGENTS.md - Project Engineering Guidelines & Rules

## 1. Product Vision & Core Philosophy
- **What We Are Building:** **Wafa Architect AI** (by Wafa Tech Lab) — a native macOS Flutter Material 3 desktop studio for personal AI software engineering, multi-phase architecture blueprints, live tool telemetry, and local workspace code inspection (`~/workspaces`).
- **Target Audience:** Software engineers and architects using a keyboard-first, low-glare macOS workspace paired with a local Node.js + LangGraph engine (`http://localhost:3333`).
- **Core Product Invariant (CRITICAL):** **Local workspace integrity, zero hardcoded design tokens, and non-blocking offline resilience take precedence over convenience.** The desktop UI must remain responsive, inspectable, and safe even when the local AI engine is offline or streaming fails.
- **UX Tone:** Calm, focused, low-glare, and engineering-grade—clear technical feedback without visual noise.

## 2. Tech Stack & Strict Package Rules
- **State Management:** `flutter_riverpod` (`NotifierProvider`, `AsyncNotifierProvider`, `Provider`). Never use legacy `StateNotifierProvider` for new feature state.
- **Networking & SSE:** `dio` exclusively for all HTTP calls, health checks, and Server-Sent Events (`ResponseType.stream` + `CancelToken`). Never add `package:http` for new networking code.
- **Desktop Shell & Panes:** `window_manager` (`WindowManager.instance.getCurrent()`, `DragToMoveArea`, min `1200x800`, hidden title bar with native traffic lights kept) and `multi_split_view`.
- **UI, Markdown & Highlighting:** `WafaTheme` (`WafaColors`, `WafaMetrics`, `WafaTypography`), `lucide_icons_flutter`, `flutter_markdown`, `re_highlight`, `flutter_animate`, and bundled offline `Inter` + `FiraCode` fonts.
- **Local Persistence:** `dart:io` (`LocalWorkspaceRepository`) for scanning/watching `~/workspaces`; `shared_preferences` strictly for lightweight UI/layout flags (pane widths, collapsed flags, endpoint override).

## 3. Architecture & Code Quality Principles
- Follow **Feature-First Clean Architecture** (`data/`, `domain/`, `application/`, `presentation/` layers per feature under `wafa_architect_ai/lib/features/`).
- Strictly adhere to **OOP, SOLID, and DRY** principles. Keep widgets small, composable, and `<= 250 lines` (prefer `<= 150 lines` for leaf widgets).
- **Local-First & Zero Telemetry:** No user source code, prompts, `.env` files, or workspace trees may ever be sent to unapproved third-party analytics or telemetry services.
- **Naming & Modern Dart 3:** `UpperCamelCase` for types, `lowerCamelCase` for members/new constants, `is`/`has`/`can`/`should` prefixes for booleans, concise `///` doc comments, pure `build()`, `const` everywhere, and exhaustive `switch` over `sealed` classes (`AgentEvent`, `Failure`, `Either<L, R>`).

## 4. Security & Workspace Integrity Invariants (CRITICAL)
- **Path Traversal Guard:** Every file path from AI `fileWritten` events or UI actions must be canonicalized and verified to stay strictly inside the active workspace root before reading or writing on disk. Reject `..` escapes.
- **Cancellable Streams (`CancelToken`):** Every `Dio` SSE stream and long-running request must bind a `CancelToken` so pressing `Esc` or clicking `Stop` closes the HTTP socket immediately with zero resource leaks.
- **Secret Hygiene:** Never log `Authorization` headers, API keys, `.env` contents, or raw workspace files to stdout (`avoid_print`).
- **Original Repo Isolation:** Never delete or overwrite the original React/Vite prototype files at repo root (`src/`, `index.html`, `package.json`). All Flutter desktop code lives inside `wafa_architect_ai/`.

## 5. Design System & Accessibility (a11y)
- **Zero Hardcoded Visuals:** All colors, spacing (`4pt` grid), radii (`6/10/14`), motion (`120–180ms` ease-out), and typography must come from `context.wafaColors`, `context.wafaMetrics`, and `context.wafaType`.
- **Shared Kit Reuse:** Reuse `WafaButton`, `WafaChip`, `WafaStatusPill`, `WafaToolBadge`, `WafaSearchField`, `WafaEmptyState`, `WafaSkeletonLine`, `WafaToastStack`, and `WafaCodeBlock`.
- **Accessibility & Motion:** Maintain WCAG AA contrast, visible `accentSky` focus rings, explicit `Semantics` labels on icon buttons/rows, macOS keyboard shortcuts (`Cmd+N`, `Cmd+K`, `Cmd+B`, `Cmd+\`, `Cmd+F`, `Cmd+Enter`, `Esc`, `Cmd+Shift+C`), and `MediaQuery.disableAnimationsOf(context)` support.

## 6. Verification & Build Workflow
- Run inside `wafa_architect_ai/` after every phase or code change:
  1. `flutter pub get` (if `pubspec.yaml` changed)
  2. `flutter analyze` — must report **0 warnings, errors, or lint issues**.
  3. `flutter test` — all unit (`Either`, UseCases, Dio mock adapter / SSE parsing) and widget tests must pass.
  4. `flutter build macos --debug` (or `flutter run -d macos`) when shell, window, or native macOS files change.

## 7. Feature Rules (Chat, Blueprint, Workspace, Inspector, Command Palette)
- **Chat & Activity Timeline:** Streaming tokens and `ToolActivity` badges (`queued`, `running`, `done`, `failed`) collapse to `"Used N tools in Xs"` on completion; failed tools expose expandable error details and one-click `Retry`.
- **Blueprint Card:** Preserve 4 collapsible phases, inline `"Request Revision"` input, `"Copy Plan"`, and `"Approve & Build"` (`Cmd+Enter`) live phase progression.
- **Workspace Explorer & Inspector:** Highlight AI-changed files with `accentAmber` dots, support right-click `Copy path` / `Reveal in Finder` / `Open in VS Code`, tabbed code inspector with line numbers, wrap toggle, font-size stepper, and `560px` slide-over drawer when collapsed.
- **11 Preview States:** Keep all 11 states (`idle` through `loadingSkeletons`) switchable via `StateSwitcherPopover` for deterministic UI verification.

## 8. Dio Networking & Backend Engine Rules
- **Strict Layer Isolation:** Neither `domain/` nor `presentation/` may import `package:dio/dio.dart` or raw DTOs. All `DioException`s and JSON payloads must be translated into `sealed class Failure` (`Either<Failure, T>`) or `sealed class AgentEvent` inside `data/`.
- **Single Client & Endpoint Source:** Configure `Dio` once in `lib/core/network/dio_client.dart`, and keep all endpoint paths, payload keys, and `useMockEngine` inside `lib/features/engine/data/engine_config.dart` (with `TODO(confirm)` for unverified backend schemas).
- **SSE Frame Parsing:** Read `Response<ResponseBody>` (`ResponseType.stream`) incrementally as UTF-8 lines, handle `: keep-alive` heartbeats cleanly, and map frames exhaustively to `AgentEvent` (`thinking`, `toolStart`, `toolEnd`, `token`, `blueprint`, `fileWritten`, `error`).
- **Mock-First Resilience:** Keep `MockAgentRepository` behind `useMockEngine` so tests and offline sessions always work deterministically.

## 9. Plan-First Feature Workflow
- **Mandatory Planning Gate:** Whenever new requirements, refactors, or backend integrations are requested, **always generate and present an implementation plan first** before modifying application code or adding dependencies.
- **Discovery Before Design:** Perform targeted read-only inspection to align the plan with real file paths, Riverpod providers, `Dio` contracts, and theme/security invariants.
- **Archive & Wait for Approval:** Archive any existing `plan.md` to `app_documents/<feature_name>_plan.md`, write the new plan in `plan.md` (Purpose, New Files, Updated Files, Domain/Dio Contracts, Testing Plan, Expected Outcome), and pause for explicit user approval before executing phased changes.

## 10. State Ownership & Engine Boundaries
- **Single-Writer Rule:** Every piece of state has one owner:
  - `LayoutController` owns pane widths/visibility persisted in `SharedPreferences`.
  - `SessionsController` owns session list, active session, and messages.
  - `WorkspaceController` owns `LocalWorkspaceRepository` tree state, open tabs, and inspector preferences.
  - `EngineController` / `ChatController` owns SSE connection health, `CancelToken` lifecycle, and streaming `AgentEvent` dispatch.
- **Honest Offline Scope:** When `http://localhost:3333` is unreachable, surface `"Engine offline"` in `WafaTitleBar` and `SmartComposer` with a `Retry` action while keeping local workspace exploration and session history fully usable.
