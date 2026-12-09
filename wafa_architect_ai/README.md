# Wafa Architect AI (macOS)

Native macOS Flutter Material 3 desktop studio for **Wafa Architect AI** by Wafa Tech Lab.

## Features
- **Custom 48px macOS Title Bar**: Native traffic-light inset, draggable window strip, inline session rename, live engine health status pill with auto-retry, and model/stack context popover.
- **Three-Pane Resizable Shell**: Collapsible Sessions Sidebar (`280px`), Conversational Canvas (min `520px`, prose max `760px`), and Workspace Explorer / Tabbed Code Inspector (`380px`, `320–560px`) with persisted `SharedPreferences` layout.
- **Keyboard-First Workflow**: `Cmd+N` (New session), `Cmd+K` (Command Palette), `Cmd+B` (Toggle sidebar), `Cmd+\` (Toggle explorer), `Cmd+F` (Search sessions), `Cmd+Enter` (Approve blueprint), `Esc` (Stop generation / close overlay), `Cmd+Shift+C` (Copy active file).
- **Live Workspace & Inspector**: `dart:io` directory scanner & watcher for `workspaces/`, right-click Finder / VS Code actions, line numbers, `re_highlight` syntax highlighting, wrap toggle, adjustable font size, and `560px` slide-over inspector drawer.
- **11 Switchable UI Preview States**: Test idle, streaming, tool-running, blueprint approval, building, tool-error, engine-offline, empty states, long code, and skeleton loading from the `States` debug switcher.
- **Clean Architecture + `dio` SSE Engine**: `AgentRepository` abstraction with `MockAgentRepository` (default) and `SseAgentRepository` (`dio` streaming + `CancelToken` + health polling).

## Setup & Run

```bash
cd wafa_architect_ai
flutter pub get
flutter analyze
flutter test
flutter run -d macos
```

## Build macOS Release

```bash
cd wafa_architect_ai
flutter build macos
```

## How to Switch from Mock to the Real Engine
1. Open [`lib/features/engine/data/engine_config.dart`](lib/features/engine/data/engine_config.dart).
2. Verify all `TODO(confirm)` endpoint paths (`/health`, `/api/agent/stream`, `/api/agent/blueprint/approve`, `/api/agent/blueprint/revise`), request payload keys, and SSE `event:` / `data:` field names against your Node.js + LangGraph backend.
3. Flip the single switch:
   ```dart
   static const bool useMockEngine = false;
   ```
4. Ensure your backend is running at `http://localhost:3333` (or update the endpoint inside the app's **Settings** modal) and relaunch the app. `EngineController` will poll `/health` automatically, surface `"Engine offline"` with auto-retry if unreachable, and stream live `AgentEvent` frames via `SseAgentRepository` (`Dio`).
