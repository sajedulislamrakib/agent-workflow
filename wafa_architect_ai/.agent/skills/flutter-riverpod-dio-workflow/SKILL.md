---
name: flutter-riverpod-dio-workflow
description: Workflow rules for Flutter Riverpod, Clean Architecture layers, Dio HTTP/SSE networking, Either<Failure, T> error handling, and macOS desktop verification.
---

# Flutter Riverpod, Clean Architecture & Dio Workflow

Use this skill whenever creating or editing Dart/Flutter files under `wafa_architect_ai/lib/` or `wafa_architect_ai/test/`.

## 1. Layer Boundaries
- **`domain/`**: Pure Dart entities, `sealed` failure/event unions, `abstract interface class` repositories, and pure UseCases. Zero `flutter/material.dart`, zero `dio`, zero `shared_preferences`.
- **`data/`**: Concrete repository implementations (`MockAgentRepository`, `SseAgentRepository`, `LocalWorkspaceRepository`), DTO mappers, `Dio` datasources, and `DioException` -> `Failure` translation.
- **`application/`**: Riverpod `Notifier` / `AsyncNotifier` controllers orchestrating UseCases and repositories, exposing immutable state to UI.
- **`presentation/`**: Stateless/Consumer UI widgets reading state via `ref.watch(...)` and dispatching intents via `ref.read(...notifier)`. Never call `Dio` directly from UI.

## 2. State Management (`flutter_riverpod`)
- Use `NotifierProvider` / `AsyncNotifierProvider` / `Provider` (never legacy `StateNotifierProvider` or `ChangeNotifierProvider` for new feature state).
- Use `ConsumerWidget` or `ConsumerStatefulWidget` for reactive widgets.
- Cancel all `Timer`s, `StreamSubscription`s, and `CancelToken`s inside `ref.onDispose(...)` or `State.dispose()`.

## 3. Networking with `dio`
- Build and configure `Dio` once in `lib/core/network/dio_client.dart` with explicit `BaseOptions` (`baseUrl`, `connectTimeout`, `receiveTimeout`, `headers`).
- Support `CancelToken` on every streaming/long-running call so `Esc` / `Stop` cancels in-flight HTTP sockets cleanly.
- For SSE (`text/event-stream`), request `ResponseType.stream` with `Accept: text/event-stream`, decode UTF-8 lines incrementally, and emit strongly typed `AgentEvent` items.
- Map `DioException` (`connectionTimeout`, `receiveTimeout`, `connectionError`, `badResponse`, `cancel`) inside `data/` into typed `Failure` subclasses (`NetworkFailure`, `TimeoutFailure`, `ServerFailure`, `CancelledFailure`) or `AgentEvent.error`.

## 4. Local Persistence (`dart:io` & `shared_preferences`)
- Use `dart:io` (`LocalWorkspaceRepository`) only inside `data/`, with debounced `Directory.watch(recursive: true)` and path-traversal guards.
- Reserve `shared_preferences` for lightweight desktop UI/layout preferences (pane widths, collapsed flags, endpoint override).

## 5. Verification Checklist
1. `flutter analyze` — **0 issues**.
2. `flutter test` — unit tests for UseCases, `Dio` mock adapter / SSE parsing, `Either` error mapping, and widget tests for UI states.
