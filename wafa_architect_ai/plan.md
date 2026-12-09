# Plan: Replace Dummy App Data with Real Backend API Data (`Dio` + Clean Architecture)

## 1. Purpose of the Plan
Replace all dummy in-memory fixtures (`MockSessionRepository`, `MockWorkspaceRepository`, `MockAgentRepository`) with live API integrations defined in `/Users/sajedulislamrakib/Downloads/Wafa Architect AI - Backend API Documentation.md`, using `Dio` (`ResponseType.stream` for SSE) and maintaining a single source of truth for all endpoints inside `lib/core/network/api_endpoints.dart`.

## 2. Backend API Contract Summary
- **Base URL:** `http://localhost:3333`
- **`GET /api/health`** -> `{ "status": "online", "engine": "Wafa Architect AI", "port": 3333, "timestamp": "..." }`
- **`POST /api/chat/stream`** (`Accept: text/event-stream`, body `{ "sessionId": ..., "message": ... }`):
  - SSE `data: { "type": "<event>", "data": <payload> }`:
    - `tool_start`: `{ "name": string, "args": map }`
    - `tool_end`: `{ "name": string }`
    - `message`: `string` (Markdown assistant reply)
    - `error`: `string` (error message)
    - `done`: `true`
  - Known tool names: `fetch_personal_coding_style`, `list_workspace_projects`, `list_project_files`, `read_project_file`, `write_project_file`, `delete_workspace_project`, `tavily_search`, `read_webpage`.
- **`POST /api/reset`** (body `{ "sessionId": ... }`) -> `{ "ok": true }`
- **`GET /api/workspaces`** -> `{ "projects": [ { "name": string, "files": [string, ...] } ] }`
- **`GET /api/workspaces/:project/file?path=<relativePath>`** -> `{ "content": string }`

## 3. Full Paths of New Files to Create
- `wafa_architect_ai/lib/core/network/api_endpoints.dart` — Single source of truth in `core/` for base URL, endpoint paths, timeouts, request/response JSON keys, SSE event types, and tool name constants.
- `wafa_architect_ai/lib/features/workspace/data/remote_workspace_repository.dart` — `Dio`-backed `WorkspaceRepository` consuming `GET /api/workspaces` and `GET /api/workspaces/:project/file?path=...`, converting flat file paths into nested `FileNode` trees and mapping `DioException` to `Either` / safe empty results.
- `wafa_architect_ai/lib/features/sessions/data/local_session_repository.dart` — `SharedPreferences`-backed `SessionRepository` persisting real user sessions locally (starting with a clean empty state instead of 5 dummy mock sessions).
- `wafa_architect_ai/test/remote_workspace_repository_test.dart` — `Dio` `HttpClientAdapter` unit tests for `GET /api/workspaces` and `GET /api/workspaces/:project/file?path=...`.

## 4. Full Paths of Existing Files to Update
- `wafa_architect_ai/lib/features/engine/data/engine_config.dart` — Set `useMockEngine = false` and delegate all route/key constants to `ApiEndpoints` inside `core/network/`.
- `wafa_architect_ai/lib/features/engine/domain/agent_repository.dart` — Add `Future<Either<Failure, Unit>> resetSession({required String sessionId})` and update `sendPrompt` contract.
- `wafa_architect_ai/lib/features/engine/data/sse_event_parser.dart` — Parse `data: { "type": "...", "data": ... }` frames (`tool_start`, `tool_end`, `message`, `error`, `done`) and map tool names to `ToolKind` + friendly labels + optional file path/workspace args.
- `wafa_architect_ai/lib/features/engine/data/sse_agent_repository.dart` — Wire `ApiEndpoints.health`, `ApiEndpoints.chatStream`, and `ApiEndpoints.resetSession` using `Dio`.
- `wafa_architect_ai/lib/features/engine/data/mock_agent_repository.dart` — Implement `resetSession` for unit tests / offline debug fallback.
- `wafa_architect_ai/lib/features/engine/application/engine_controller.dart` — Store `engineName` from `/api/health` and poll `GET /api/health` via `Dio`.
- `wafa_architect_ai/lib/features/chat/application/chat_controller.dart` — Send real `{sessionId, message}` prompts, match `tool_end` by tool name, trigger `workspaceControllerProvider.notifier.refresh()` when stream completes (and on `write_project_file`), and call `resetSession` on new/deleted sessions.
- `wafa_architect_ai/lib/features/sessions/domain/session_repository.dart` & `sessions_controller.dart` — Switch default `sessionRepositoryProvider` to `LocalSessionRepository` (persisting real conversations, no dummy sessions on startup).
- `wafa_architect_ai/lib/features/workspace/application/workspace_controller.dart` — Switch default `workspaceRepositoryProvider` to `RemoteWorkspaceRepository` (using `Dio` + `ApiEndpoints`), remove dummy `MockWorkspaceRepository` fallback, and add clean refresh/open support.
- `wafa_architect_ai/lib/features/shell/presentation/wafa_shell_screen.dart` & `title_bar.dart` — Surface live engine name/status, handle real empty workspaces/sessions, and trigger `resetSession` on `New Session`.
- `wafa_architect_ai/test/` — Update existing tests to pass with the real API defaults (`useMockEngine = false`, empty initial session/workspace repositories unless overridden in tests) and verify `SseEventParser`, `SseAgentRepository`, and `RemoteWorkspaceRepository` with `Dio` `HttpClientAdapter`.

## 5. Expected Outcome
On startup, the app connects to `http://localhost:3333/api/health`, loads real workspaces from `GET /api/workspaces`, loads real file contents on click from `GET /api/workspaces/:project/file?path=...`, streams real LangGraph SSE events from `POST /api/chat/stream`, refreshes workspaces after each turn, and resets backend conversation memory via `POST /api/reset` — with zero hardcoded dummy sessions or dummy workspace files.
