# Plan: Replace All Dummy App Data with Real API Data (Dio + Clean Architecture)

## 1. Purpose of the Plan
Transition **Wafa Architect AI** from mock/dummy in-memory fixtures (`MockSessionRepository`, `MockWorkspaceRepository` fallback, `MockAgentRepository`, and hardcoded model/stack lists) to live API-driven data via `Dio` (`SseAgentRepository`, `RemoteSessionRepository`, optional `RemoteWorkspaceRepository` / strict local `LocalWorkspaceRepository`, and `RemoteEngineCatalogRepository`), while keeping Clean Architecture boundaries (`domain/` and `presentation/` isolated from `dio`) and honest offline/empty states when the backend is unreachable.

## 2. Current Dummy Data Inventory Found
1. **Sessions (`lib/features/sessions/`)**:
   - `MockSessionRepository` (`mock_session_repository.dart`) returns 5 hardcoded sessions + `kInitialBlueprint`.
   - `SessionsController` loads synchronously from `MockSessionRepository` without API persistence (`create`, `rename`, `pin`, `delete`, `fetch`).
2. **Workspaces (`lib/features/workspace/`)**:
   - `LocalWorkspaceRepository` (`local_workspace_repository.dart`) scans `~/workspaces` via `dart:io`, but falls back to `MockWorkspaceRepository` (`buildMockWorkspaces()`) when `~/workspaces` is empty or missing.
3. **Engine & SSE Stream (`lib/features/engine/`)**:
   - `EngineConfig.useMockEngine` (`engine_config.dart`) defaults to `true`, routing `agentRepositoryProvider` to `MockAgentRepository`.
   - Routes and JSON keys in `engine_config.dart` currently contain `TODO(confirm)` placeholders.
4. **Model & Stack Options (`lib/features/shell/domain/shell_models.dart`)**:
   - `kModelOptions` and `kStackOptions` are static lists instead of fetched from a backend config/models endpoint (with graceful cached/default fallback if offline).

## 3. Full Paths of New Files to Create
- `wafa_architect_ai/lib/features/sessions/data/remote_session_repository.dart` — `Dio`-backed implementation of `SessionRepository` (`fetchSessions`, `createSession`, `updateSession`, `deleteSession`) mapping DTOs & `DioException` to `Either<Failure, T>`.
- `wafa_architect_ai/lib/features/sessions/data/session_dto.dart` — JSON DTO & mapper for `SessionItem`, `ChatMessage`, `ToolActivity`, and `BlueprintData`.
- `wafa_architect_ai/lib/features/workspace/data/remote_workspace_repository.dart` — (if workspaces are managed by backend API; otherwise strict `LocalWorkspaceRepository` without mock fallback).
- `wafa_architect_ai/lib/features/engine/data/remote_catalog_repository.dart` — `Dio` datasource fetching available reasoning models & stack presets.
- `wafa_architect_ai/test/remote_session_repository_test.dart` — `Dio` `HttpClientAdapter` unit tests for session CRUD, JSON mapping, and failure handling.

## 4. Full Paths of Existing Files to Update
- `wafa_architect_ai/lib/features/engine/data/engine_config.dart` — Set `useMockEngine = false`, add session/model/workspace endpoint constants and confirmed JSON field keys, and support runtime base URL from `modelContextProvider`.
- `wafa_architect_ai/lib/features/engine/application/engine_controller.dart` — Wire real `SseAgentRepository` using confirmed `EngineConfig` routes, health polling, and reactive reconnection when endpoint changes in Settings.
- `wafa_architect_ai/lib/features/sessions/domain/session_repository.dart` — Convert `SessionRepository` to async `Either<Failure, ...>` CRUD contract (`fetchSessions`, `createSession`, `renameSession`, `togglePin`, `deleteSession`).
- `wafa_architect_ai/lib/features/sessions/application/sessions_controller.dart` — Load sessions asynchronously from `RemoteSessionRepository` (showing loading skeletons during fetch, empty state when empty, and error toast + retry on failure).
- `wafa_architect_ai/lib/features/workspace/data/local_workspace_repository.dart` — Remove `MockWorkspaceRepository` fallback when `disableMockFallback` / real mode is active so missing `~/workspaces` renders `"No workspaces yet"` honestly (or fetch from API if backend exposes workspace endpoints).
- `wafa_architect_ai/lib/features/shell/application/layout_controller.dart` & `wafa_architect_ai/lib/features/shell/presentation/title_bar_context_popover.dart` — Load model/stack options from `RemoteCatalogRepository` with offline fallback.
- `wafa_architect_ai/lib/features/shell/presentation/wafa_shell_screen.dart` — Bind async session loading state, real workspace refresh, and live engine offline/retry states.
- `wafa_architect_ai/test/command_palette_states_test.dart` & `wafa_architect_ai/test/sessions_test.dart` — Update tests to use fake/mock `SessionRepository` / `HttpClientAdapter` overrides cleanly.

## 5. Domain / Dio Contracts Needed Before Implementation
Before writing `RemoteSessionRepository`, `SseAgentRepository` payload bindings, or `RemoteCatalogRepository`, we need confirmation on the real API contract:
1. **Base URL & Auth**: Is the API running at `http://localhost:3333` or another URL, and does it require an API key / `Authorization` header?
2. **Sessions API**: Endpoints & JSON payloads for listing sessions + messages, creating, renaming, pinning, and deleting sessions (or whether sessions should remain local-only / SQLite / JSON file while only the AI engine is remote).
3. **Workspaces Source**: Should workspaces come strictly from local disk (`~/workspaces` via `dart:io`, showing empty state if none exist) or from a backend REST endpoint (e.g., `GET /api/workspaces`)?
4. **Agent SSE & Blueprints**: Confirmed paths and JSON schemas for `/health`, prompt streaming (`event:` names + `data:` fields), blueprint approve/revise, and `/models` (if any).

## 6. Testing Plan
- Unit tests (`Dio` custom `HttpClientAdapter`):
  - `RemoteSessionRepository`: list, create, rename, pin, delete, and HTTP/timeout `Failure` mapping.
  - `SseAgentRepository` & `SseEventParser`: full SSE lifecycle against the confirmed backend schema.
  - `LocalWorkspaceRepository`: real disk scanning without mock fallback returning empty list when `~/workspaces` has no projects.
- Widget tests:
  - Loading skeleton -> populated sessions -> empty state -> API error + retry flows.
- Verification gate: `flutter analyze` (0 issues), `flutter test`, and `flutter build macos --debug`.

## 7. Expected Outcome
All dummy fixtures (`MockSessionRepository`, `MockWorkspaceRepository` fallback, `MockAgentRepository`, and static model lists) are replaced by live `Dio` API + real `dart:io` filesystem data with zero hardcoded mock threads, full Clean Architecture isolation, and clean offline/empty error handling.
