---
description: Enforce local workspace path safety, zero unauthorized telemetry, and secret/credential hygiene across macOS desktop workflows.
globs:
  - "wafa_architect_ai/lib/features/workspace/**"
  - "wafa_architect_ai/lib/features/engine/**"
  - "wafa_architect_ai/lib/core/network/**"
  - "wafa_architect_ai/macos/Runner/**"
---

# Local Workspace Security & Privacy Guardrails

1. **Workspace Path Traversal Guard:**
   - Canonicalize and validate any relative `filePath` received from AI `fileWritten` events or UI actions against the active workspace root before reading or writing on disk. Reject `..` escapes or writes outside `workspaces/`.
2. **Zero Unauthorized Telemetry & Secret Hygiene:**
   - Never add third-party analytics, crash uploaders, or unapproved HTTP endpoints. All AI/engine traffic goes strictly to the user-configured local engine (`engine_config.dart`, default `http://localhost:3333`) unless explicitly configured.
   - Never log `Authorization` headers, API keys, `.env` contents, or full workspace source files to stdout (`avoid_print`).
3. **Single Source of Truth for Endpoints:**
   - All backend routes, query parameters, timeouts, and JSON field keys live in `lib/features/engine/data/engine_config.dart` with `useMockEngine` toggling cleanly between `MockAgentRepository` and `Dio`-backed `SseAgentRepository`.
4. **Local-First Resilience:**
   - Engine unavailability (`engineOffline`) must degrade gracefully with clear status pills, disabled send controls, and one-click retry—never crashing or blocking local workspace browsing or session history inspection.
