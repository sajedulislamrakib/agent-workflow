# AGENT.md - Wafa Architect AI Engineering Guidelines & Guardrails

## 1. Product Vision & Core Philosophy
- **What We Are Building:** **Wafa Architect AI** (by Wafa Tech Lab) — a native macOS Flutter Material 3 desktop studio for personal AI software engineering, multi-phase architecture blueprints, live tool telemetry, and local workspace code inspection.
- **Core Product Invariants:**
  - **Low-Glare Precision:** Warm dark slate elevation layers (`#121418` -> `#28303D`) with warm parchment ink (`#E4E1D8`) and 1px structural borders.
  - **Keyboard-First Desktop Ergonomics:** Every core action (`Cmd+N`, `Cmd+K`, `Cmd+B`, `Cmd+\`, `Cmd+F`, `Cmd+Enter`, `Esc`, `Cmd+Shift+C`) works smoothly from the keyboard with visible `accentSky` focus rings.
  - **Local-First & Honest Resilience:** Workspace browsing (`~/workspaces`) and session inspection always work locally even when the local Node.js + LangGraph engine (`localhost:3333`) is offline.
- **Original Web Prototype Guardrail:** Never delete or overwrite the original React/Vite files at repo root (`src/`, `index.html`, `package.json`). All Flutter desktop code lives under `wafa_architect_ai/`.

## 2. Tech Stack & Strict Package Rules
- **State Management:** `flutter_riverpod` (`NotifierProvider`, `AsyncNotifierProvider`, `Provider` — never legacy `StateNotifierProvider` for new state).
- **Networking & SSE:** `dio` (`^5.11.1`) exclusively for HTTP requests, health checks, and Server-Sent Events (`ResponseType.stream` + `CancelToken`). Never use `package:http` for new networking code.
- **Desktop Chrome & Layout:** `window_manager` (`WindowManager.instance.getCurrent()`, `DragToMoveArea`, min `1200x800`, hidden title bar with native traffic lights kept) and `multi_split_view` persisted via `shared_preferences`.
- **UI & Code Rendering:** `lucide_icons_flutter` (compatible with Flutter 3.47+ final `IconData`), `flutter_markdown`, `re_highlight`, `flutter_animate`, and bundled offline `Inter` + `FiraCode` fonts in `assets/fonts/`.

## 3. Feature-First Clean Architecture (MANDATORY)
Every feature under `wafa_architect_ai/lib/features/<feature>/` must follow strict layer separation:
```text
lib/
  core/
    constants/    # LayoutLimits, keyboard shortcuts
    error/        # Either<L, R>, Unit, sealed Failure hierarchy
    network/      # Dio client factory, interceptors, SSE stream reader
    theme/        # WafaColors, WafaMetrics, WafaTypography, buildWafaTheme()
    utils/        # Date buckets, macOS Finder/VS Code helpers, code highlighter
    widgets/      # Reusable UI kit (WafaButton, WafaChip, WafaToolBadge, etc.)
  features/
    <feature>/
      domain/       # Pure Dart entities, sealed unions, repository interfaces, UseCases
      data/         # Dio datasources, local dart:io repositories, DTO mappers, engine_config.dart
      application/  # Riverpod Notifier controllers orchestrating UseCases & repositories
      presentation/ # Pure UI widgets (<= 250 lines per file), dialogs, panes
```
- **Strict Dependency Rule:**
  - `domain/` must contain **zero** imports of `package:flutter/material.dart`, `package:dio/dio.dart`, or `shared_preferences`.
  - `presentation/` must **never** import `package:dio/dio.dart`, raw DTOs, or `dart:io` filesystem implementations directly. It talks only to `application/` (Riverpod providers) and `domain/` models.
  - `data/` implements `domain/` repository interfaces, translates DTOs, and catches/maps every `DioException` or `FileSystemException` into `Either<Failure, T>` or `AgentEvent.error`.

## 4. Dio & SSE Networking Guardrails
- **Single Client Factory:** Configure `Dio` once in `lib/core/network/dio_client.dart` (`baseUrl`, `connectTimeout`, `receiveTimeout`, JSON headers, and safe logging interceptor that redacts secrets).
- **Cancellable Streams:** Every `SseAgentRepository` stream and long-running request must accept a `CancelToken`. Pressing `Esc` or clicking `Stop` cancels the `CancelToken` immediately and closes the underlying stream cleanly.
- **SSE Parsing:** Request `Options(responseType: ResponseType.stream, headers: {'Accept': 'text/event-stream'})`, decode UTF-8 lines incrementally, ignore `: keep-alive` comments, accumulate multi-line `data:` blocks per `event:`, and emit `sealed class AgentEvent` (`thinking`, `toolStart`, `toolEnd`, `token`, `blueprint`, `fileWritten`, `error`).
- **Centralized Endpoint Config:** Keep all endpoint paths, payload field names, and `useMockEngine` inside `lib/features/engine/data/engine_config.dart` with explicit `TODO(confirm)` markers until verified against the backend.
- **Mock-First Testability:** Always keep `MockAgentRepository` behind `useMockEngine` so UI development and widget tests run deterministically offline without a live server.

## 5. Coding Standards, SOLID, DRY & Modern Dart 3
- **OOP, SOLID & DRY:** Extract repeated UI or domain logic into single reusable widgets (`lib/core/widgets/`) or pure domain UseCases (`domain/`). Keep presentation files `<= 250 lines`.
- **Naming Conventions:**
  - Classes, `typedef`s, `enum`s, `extension`s: `UpperCamelCase`
  - Functions, methods, variables, parameters, new `const` constants: `lowerCamelCase`
  - Files, directories, packages: `lowercase_with_underscore`
  - Private members: `_lowerCamelCase`
  - Booleans & boolean-returning getters/methods: prefix with `is`, `has`, `can`, or `should` (e.g., `isStreaming`, `hasError`, `canSend`, `shouldAutoScroll`).
- **Doc Comments & Purity:**
  - Write concise `///` doc comments on public classes, interfaces, UseCases, and methods.
  - Keep `build()` 100% pure—never trigger network calls, `Dio` requests, disk writes, or toast side effects directly during `build()`.
  - Prefer `const` constructors and `const` widgets everywhere possible.
- **100% Modern Dart 3:** Use `sealed` classes (`AgentEvent`, `Failure`, `Either`), enhanced `enum`s, exhaustive `switch` expressions, pattern matching, and immutable `@immutable` models with `copyWith`.
- **Resource Disposal:** Always dispose `TextEditingController`, `FocusNode`, `ScrollController`, `AnimationController`, `MultiSplitViewController`, `Timer`, `StreamSubscription`, and `CancelToken`.

## 6. Design System & Accessibility (a11y) Guardrails
- **Zero Hardcoded Visuals:** Always resolve colors via `context.wafaColors`, spacing/radii/motion via `context.wafaMetrics` (`4pt` grid, `6/10/14` radii), and typography via `context.wafaType`.
- **Accessibility:** Maintain WCAG AA contrast, visible `accentSky` focus rings on focusable controls, explicit `Semantics` labels on icon buttons/interactive controls, and honor `MediaQuery.disableAnimationsOf(context)` (`WafaMetrics.motionOrZero`).

## 7. Security & Local Workspace Invariants
- **Path Traversal Protection:** Before reading/writing any AI-referenced path inside `LocalWorkspaceRepository`, canonicalize it and verify it stays strictly within the active workspace root.
- **Zero Telemetry & Secret Hygiene:** Never add analytics SDKs, never transmit workspace files to unconfigured third parties, and never print API keys, auth headers, or `.env` contents (`avoid_print`).
- **macOS Entitlements:** Keep `com.apple.security.network.client` enabled (and `network.server` in debug) with App Sandbox disabled for local `~/workspaces` access, as documented in `wafa_architect_ai/DECISIONS.md`.

## 8. Plan-First & Archival Workflow
- **Mandatory Planning Gate:** Before implementing cross-feature refactors, new features, or backend integration:
  1. If `plan.md` already exists, archive it to `app_documents/<feature_name>_plan.md`.
  2. Write the new phased plan in `plan.md` covering: Purpose, New Files, Existing Files to Update, Domain/Dio Contract Changes, Testing Plan, and Expected Outcome.
  3. Present open questions/clarifications and wait for explicit user approval before modifying code.
- **Decisions Log:** Record architectural assumptions and trade-offs in `wafa_architect_ai/DECISIONS.md`.

## 9. Verification Gate & Git Discipline
Run inside `wafa_architect_ai/` after every phase or approved change:
1. `flutter pub get` (when `pubspec.yaml` changes)
2. `flutter analyze` — must report **0 issues, warnings, or lint errors**.
3. `flutter test` — all unit (`Either`, UseCases, Dio mock adapter / SSE parsing) and widget tests must pass.
4. `flutter build macos --debug` (or `flutter run -d macos`) — confirm clean macOS build & launch.
5. Commit cleanly per phase (`feat(phase-N): ...` or `chore(...)`); never push unless explicitly requested.
