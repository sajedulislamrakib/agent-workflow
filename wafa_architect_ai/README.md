# Wafa Architect AI (macOS)

Native macOS Flutter desktop studio for **Wafa Architect AI** by Wafa Tech Lab.

## Features
- **Custom 48px macOS Title Bar**: Native traffic-light inset, draggable window strip, inline session rename, live engine status pill, and model/stack context popover.
- **Three-Pane Resizable Shell**: Collapsible Sessions Sidebar (`280px`), Conversational Canvas (min `520px`, prose max `760px`), and Workspace Explorer / Tabbed Code Inspector (`380px`, `320–560px`) with persisted `SharedPreferences` layout.
- **Keyboard-First Workflow**: `Cmd+N` (New session), `Cmd+K` (Command Palette), `Cmd+B` (Toggle sidebar), `Cmd+\` (Toggle explorer), `Cmd+F` (Search sessions), `Cmd+Enter` (Approve blueprint), `Esc` (Stop generation / close overlay), `Cmd+Shift+C` (Copy active file).
- **Live Workspace & Inspector**: `dart:io` directory scanner & watcher for `workspaces/`, right-click Finder / VS Code actions, line numbers, `re_highlight` syntax highlighting, wrap toggle, adjustable font size, and `560px` slide-over inspector drawer.
- **11 Switchable UI Preview States**: Test idle, streaming, tool-running, blueprint approval, building, tool-error, engine-offline, empty states, long code, and skeleton loading from the `States` debug switcher.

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

## Switching from Mock to the Real Engine
Backend wiring (Phase 8) uses `AgentRepository` with `useMockEngine` in `lib/features/engine/data/engine_config.dart` (ready to be wired after confirming endpoint paths and SSE payload shapes).
