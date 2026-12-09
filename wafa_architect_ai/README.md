# Wafa Architect AI (macOS)

Native macOS Flutter Material 3 desktop studio for **Wafa Architect AI** by Wafa Tech Lab.

## Features
- **Custom 48px macOS Title Bar**: Native traffic-light inset, draggable window strip, inline session rename, live engine health status pill with auto-retry, and model/stack context popover.
- **Three-Pane Resizable Shell**: Collapsible Sessions Sidebar (`280px`), Conversational Canvas (min `520px`, prose max `760px`), and Workspace Explorer / Tabbed Code Inspector (`380px`, `320–560px`) with persisted `SharedPreferences` layout.
- **Keyboard-First Workflow**: `Cmd+N` (New session), `Cmd+K` (Command Palette), `Cmd+B` (Toggle sidebar), `Cmd+\` (Toggle explorer), `Cmd+F` (Search sessions), `Cmd+Enter` (Approve blueprint), `Esc` (Stop generation / close overlay), `Cmd+Shift+C` (Copy active file), `Cmd+Shift+L` (Toggle light / dark theme).
- **Light & Dark Themes**: Warm stone Dark and Light themes (`WafaColors.dark` / `WafaColors.light`) with `Dark` / `Light` / `System` selection in Settings, Title Bar toggle, Command Palette, and `SharedPreferences` persistence.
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

## How to Switch Between Real Engine and Mock Mode
- **Single Source of Truth for Endpoints:** All backend routes, timeouts, JSON keys, and SSE event types live in [`lib/core/network/api_endpoints.dart`](lib/core/network/api_endpoints.dart).
- **Live Backend Mode (Default):** `EngineConfig.useMockEngine` in [`lib/features/engine/data/engine_config.dart`](lib/features/engine/data/engine_config.dart) is set to `false`. The app connects to `http://localhost:3333` (`GET /api/health`, `POST /api/chat/stream`, `POST /api/reset`, `GET /api/workspaces`, `GET /api/workspaces/:project/file`).
- **Offline Mock Mode:** To run without a local backend server, set `EngineConfig.useMockEngine = true` in `engine_config.dart` (or override `agentRepositoryProvider` / `workspaceRepositoryProvider` / `sessionRepositoryProvider` in tests).
