---
description: Enforce Feature-First Clean Architecture, Either<Failure, T> error boundaries, and strict Dio isolation inside the data layer.
globs:
  - "wafa_architect_ai/lib/**"
  - "wafa_architect_ai/test/**"
---

# Clean Architecture & Dio Networking Rules

1. **Strict Feature-First Layering:**
   - Every feature under `lib/features/<feature>/` separates `domain/`, `data/`, and `presentation/` (plus optional `application/` for Riverpod controllers/notifiers).
   - **Dependency Rule:** `domain/` contains pure Dart entities, repository contracts (`abstract interface class`), `sealed class Failure`, and UseCases—zero Flutter UI imports and zero `dio` / `shared_preferences` / `dart:io` implementation imports.
   - `presentation/` depends only on `domain/`, `application/` (Riverpod providers), and `core/theme/` + `core/widgets/`. It must **never** import `package:dio/dio.dart` or raw DTOs.
   - `data/` implements `domain/` repository interfaces, parses DTOs, manages `dio` requests/SSE streams, and maps every `DioException` or parse error into typed `Failure` or `AgentEvent.error`.

2. **Dio Client & SSE Streaming Discipline:**
   - Centralize `Dio` configuration (base URL from `engine_config.dart`, timeouts, JSON headers, safe interceptors) inside `lib/core/network/dio_client.dart`.
   - Every stream or long-running request must accept a `CancelToken` so pressing `Esc` or tapping `Stop` aborts the underlying HTTP socket cleanly without resource leaks.
   - Parse Server-Sent Events (`text/event-stream`) from `Response<ResponseBody>` (`ResponseType.stream`) incrementally using UTF-8 + `LineSplitter`, handling multi-line `data:` frames and `: keep-alive` heartbeats cleanly.

3. **Result & Failure Handling:**
   - Never throw raw exceptions across layer boundaries. Use `Either<Failure, T>` (`Left` / `Right`) or `sealed class AgentEvent` with exhaustive `switch` expressions.
   - Keep widget/page files modular and `<= 250 lines`.
