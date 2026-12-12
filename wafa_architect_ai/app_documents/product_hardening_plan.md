# Plan: Dynamic & Full-Functional — Product Hardening (Provider Freedom First)

> **Status:** AWAITING APPROVAL (AGENTS.md §9 gate). No application code changes until approved.
> **Intent source:** Confirmed interview-me statement (2026-12-10): shippable macOS product for *other*
> engineers; wedge = quota/cost/vendor lock-in; bundled auto-spawn engine; provider-freedom journey first;
> breadth (MCP/Brain/Flutter-Tools/8-settings depth, Windows/Linux, cloud/team) explicitly out of v1 scope.
> **Previous plan archived:** `app_documents/dual_theme_plan.md` (Dual Dark/Light Theme — already implemented:
> `theme_controller.dart`, `WafaColors.light`, `theme_toggle_test.dart` all present).

## 1. Purpose of the Plan

Make Wafa Architect AI genuinely **dynamic and full-functional for a stranger**, in dependency order:

1. The app **auto-starts, supervises, and stops** the Node engine (`http://localhost:3333`) — zero terminal steps.
2. **Kilo-style provider freedom**: add any OpenAI-compatible/Gemini/Ollama provider, auto-fetch *all* offered
   models, configure tier/reasoning per model, test-ping, and see them everywhere (top-bar selector, 11-role matrix).
3. Prove the existing live wiring end-to-end (SSE `fastMode`, `/plan` approval, worktrees, sprint queue) against
   the **real running backend**, fix contract breaks only, and freeze breadth features.
4. Package as a distributable macOS beta (Developer ID + notarized DMG) once journeys 1–3 pass on a clean run.

Everything else already exists in code (see §2 audit) — this plan deliberately does **not** re-build UI screens.
It closes the last-mile gaps between "wired to a manually-started local backend" and "product a stranger can run."

## 2. Audit Evidence (verified 2026-12-10, this machine)

### Flutter client (`wafa_architect_ai/`, 131 Dart files)
- `flutter analyze` → **0 issues**. `flutter test` → **85 passed** (27 test files; fakes under `test/fakes/` only).
- No mock repositories / fake progress in `lib/` (grep: only legitimate timers — health poll, search debounce,
  copy-button reset). Remote Dio repositories exist for every feature: `engine` (SSE + model router), `chat`,
  `sessions`, `workspace` (+remote project/worktree), `agile`, `orchestrator`, `mcp`, `settings_tools`, `shell`.
- 8 settings categories wired in `settings_screen.dart`: general, models, roles, mcp, budget, rules, flutter, telemetry.
- `fastMode` fully wired: composer toggle / `/fast` → `ChatController` → SSE request `fastMode` key.
- Single endpoint source: `lib/core/network/api_endpoints.dart`; Dio only in `data/` + `core/network/`.
- Entitlements: `network.client`, `network.server`, `files.user-selected.read-write` present; **sandbox = false**
  in both Debug and Release (correct for `Process.start` + arbitrary folders; implies Developer ID distribution,
  not Mac App Store).
- **Gap A — no engine spawn:** Flutter never starts the backend. `Process.run` is used only for Finder/VS Code.
  The Settings "Auto-spawn sub-agents" toggle (`settings_general_section.dart`) is a sub-agent preference,
  **not** engine supervision. On a stranger's Mac the app today can only show "Engine offline".
- **Gap B — single-model registration only:** `settings_models_section.dart` registers one model at a time
  (id, modelName, baseURL, apiKeyEnv, apiKey). Ollama *local* discovery exists; there is **no fetch-all-models
  discovery for custom providers** (no upstream `/v1/models` call anywhere).

### Backend (`~/Developer/Company/wafa-architect-ai/`, separate repo — note cross-repo change)
- Express/TS, ~70 routes across 12 routers (`src/routes/*.ts`): health, chat SSE, models, roles, project,
  portfolio, agile, orchestrator+worktrees, mcp+budget, flutter/blueprints, ops (approvals/voice/brain), jobs+sessions.
  Route set matches Flutter `ApiEndpoints` closely (contract audit in Phase 0 will confirm every path/key).
- Started manually (`npx tsx src/server.ts`, ~2s to listen) and smoke-verified live:
  `GET /api/health` → 200 `online` with capabilities; `GET /api/models` → Ollama `qwen2.5-coder:7b` +
  Gemini entries, `activeOverride: local-ollama`, keys masked as `hasApiKey`; `GET /api/commands`, `GET /api/agents/roles` → 200.
- **Gap B (backend half):** `registerCustomModelProvider` (`src/config/model-router.ts:463`) registers a
  *single* model and persists `storedApiKey` to disk state. No provider-models discovery endpoint exists.
- Engine is **not currently running** by default (port 3333 free until manually started) — honest offline UI today.

### Net assessment vs `docs/project.md` pillars
| Pillar | Code | Live-verified | Blocker |
|---|---|---|---|
| 1 Provider freedom | Single-model register + Ollama discovery + test ping | `/api/models` read | **No fetch-all-models discovery (Gap B); key-persistence audit needed** |
| 2 Streaming / fastMode | SSE parser + composer wiring | Not yet (needs live SSE run) | Phase 3 verification |
| 3 11-role / DAG plan | Roles CRUD + orchestrator UI/cards | Roles read 200 | Phase 4 live journey |
| 4 Worktrees + sprint queue | Remote repos + dialogs | Not yet | Phase 4 live journey |
| 5 Workspace / MCP hub | All endpoints wired | Not yet | Freeze breadth; contract-fix only |
| 6 Dynamic UX / zero-mock | Verified in `lib/` (above) | Settings 8/8 wired | — |

## 3. Phased Work (each phase ends at the §6 verification gate before the next starts)

### Phase 0 — Contract freeze & live baseline (no new features)
- Start backend; run the existing backend smoke script (`npm run smoke` in backend repo) + curl every
  Flutter-used endpoint group; record request/response keys vs `ApiEndpoints` constants in a table in this plan's
  follow-up commit message / `docs/`.
- Fix only mismatches found (candidates to check: `DELETE /api/agents/roles/all` documented in `project.md`
  vs backend `DELETE /api/agents/roles/:role`; any payload-key drift in models/chat).
- Confirm `/api/health` capabilities gating: UI features that assume an absent capability degrade honestly.

### Phase 1 — Engine supervisor: bundled auto-spawn (Gap A) ← product-critical
- Flutter spawns the backend as a child process on launch (if not already healthy on :3333), waits for
  `/api/health`, adopts an already-running engine instead of fighting for the port, restarts on crash with
  backoff, and SIGTERMs cleanly on quit. Engine stdout/stderr → `~/Library/Logs/WafaArchitectAI/engine.log`,
  tail-viewable in Settings → General (supportability for other engineers).
- Sub-phase 1a (beta): spawn with a **system Node** (`node` on PATH) running a bundled/compiled backend build.
  Sub-phase 1b (product): **bundle a Node runtime + compiled backend** (`dist/server.js`) inside `.app/Contents/Resources`
  so install = drag-and-drop. Backend needs a production build (`npm run build`, no `tsx watch` on user machines).
- Respect AGENTS invariants: lifecycle owned by one controller; endpoint override in `shared_preferences` still wins;
  if spawn fails (no Node, port owned by foreign process) → existing honest "Engine offline" + Retry, never a hang.

### Phase 2 — Kilo-style provider discovery (Gap B) ← wedge journey, do right after Phase 1a
- Backend: `POST /api/models/discover` `{ providerType, baseUrl, apiKey? }` → `{ models: [{ id, label, contextLength? }] }`
  by calling the provider's models endpoint server-side (OpenAI-compatible `GET {baseUrl}/models`; Gemini model list;
  Ollama `/api/tags` already covered by `/api/models/ollama/local`). Strict timeout, errors as `Failure`, **never log keys**.
- Flutter: "Add Custom Provider" dialog (id, name, providerType, baseUrl, apiKey) → Discover → checklist of offered
  models, each with tier (fast/coding/architect) + reasoning (auto/low/medium/high) → Register selected →
  `POST /api/models/register` per model → appears in top-bar selector + 11-role matrix; per-model Test ping reuses
  existing `POST /api/models/:id/test`.
- Secrets hardening: prefer `apiKeyEnv`; password-obscured key field; controllers cleared after submit (already done);
  audit backend disk-state file (location + `0600` permissions + delete-on-model-removal) before beta.

### Phase 3 — Streaming / fastMode live hardening
- Live SSE runs: plain prompt, `fastMode: true`, `/fast` — assert first token < 1s locally, token/chunk/delta
  rendering without duplicated terminal text, `⚡ Instant` badge; Esc/Stop cancels socket via `CancelToken`
  (`cancel_token_binder.dart`); simulate 429 → `fallback_triggered` pill + budget page reflects fallback order.

### Phase 4 — Core autonomous journey live verification
- `/plan` on a real project → `plan_approval_required` gate → Approve → specialist lanes + handoff chips;
  destructive action → `approval_required` card; worktree create → edit → merge & cleanup; queue 2 backlog
  stories → pause/resume. Fix breaks only; no new breadth (MCP/Brain/Flutter-Tools frozen at current wiring).

### Phase 5 — Packaging beta (after 1b decision, see §7)
- Developer ID signing + notarization (sandbox stays false — document why), DMG build, first-run screen:
  detect Ollama (hint + install link if absent), zero-config path to a working chat. Add `scripts/verify.sh`
  (Flutter repo) running backend typecheck+smoke **and** `flutter analyze/test` in one gate.

## 4. New Files to Create

Flutter (`wafa_architect_ai/lib/...`, feature-first clean architecture, ≤250-line widgets, Riverpod `NotifierProvider`s):
- `lib/features/engine/domain/engine_supervisor.dart` — supervisor interface + sealed `EngineSupervisorState` (stopped/starting/running/failed).
- `lib/features/engine/data/process_engine_supervisor.dart` — `Process.start` node + bundled backend, log file, health wait, SIGTERM teardown, crash-restart backoff.
- `lib/features/engine/application/engine_supervisor_controller.dart` — owns supervisor lifecycle; feeds existing `EngineController` health state.
- `lib/features/shell/presentation/add_provider_dialog.dart` — Kilo-style popup: provider fields → discover → per-model tier/reasoning checklist → register.
- `test/engine_supervisor_test.dart`, `test/provider_discovery_test.dart`, `test/live_contract_test.dart` (live tests gated by `WAFA_E2E=1`, skipped in CI-less runs).

Backend (`~/Developer/Company/wafa-architect-ai/src/...` — separate repo, committed separately):
- `src/services/model-discovery.ts` — provider models fetching (OpenAI-compat / Gemini), timeouts, key-safe errors.
- `dist/` production build entry (`npm run build`) so Phase 1b needs no `tsx` on user machines.

## 5. Existing Files to Update

Flutter:
- `lib/core/network/api_endpoints.dart` — add `modelsDiscover = '/api/models/discover'` + discovery payload keys (only here).
- `lib/features/engine/domain/model_router_repository.dart` + `data/remote_model_router_repository.dart` — `discoverProviderModels(draft)` → `Either<Failure, List<DiscoveredModel>>`; no `package:dio` above `data/`.
- `lib/features/engine/application/model_router_controller.dart` — discovery state + multi-register use-case calls.
- `lib/features/shell/presentation/settings_models_section.dart` — replace single-model form primacy with Add-Provider dialog launch (keep Ollama import + test/delete).
- `lib/features/shell/presentation/settings_general_section.dart` — engine supervisor status (Auto-start toggle wired to supervisor, not just a pref), log tail viewer, endpoint override unchanged.
- `lib/features/engine/application/engine_controller.dart` — consume supervisor state; health poll/retry behavior unchanged when engine is user-started.
- `lib/main.dart` / `macos/Runner/*` — app-quit teardown hook for the child process; Resources bundling in the macOS target (Phase 1b/5).
- `pubspec.yaml` — only if needed (no new deps planned for 1a/2/3/4; Phase 1b bundling is Xcode/Resources, not a package).

Backend (`~/Developer/Company/wafa-architect-ai/`):
- `src/routes/models.routes.ts` — `POST /api/models/discover` route.
- `src/config/model-router.ts` — disk-state key audit/permissions; ensure model delete clears stored key (verify in Phase 0).
- `package.json` — `build` script for production bundle; `smoke` extended with discovery dry-run (no real keys in CI).

## 6. Domain / Dio Contracts

- No `package:dio` imports in `domain/` or `presentation/` (unchanged invariant). New discovery call:
  domain `discoverProviderModels(ProviderDiscoveryDraft) → Either<Failure, List<DiscoveredModel>>`;
  `data/` maps `DioException`/JSON into `Failure` using only `ApiEndpoints` constants
  (`modelsDiscover`, `keyProvider`, `keyBaseURL`, `keyApiKey`, `keyModels`, `keyId`, `keyLabel`, …).
- Supervisor is platform infrastructure (`dart:io` `Process`) behind a domain interface; `presentation/` sees
  only sealed state + plain callbacks. API keys: sent once over loopback to the local backend, never logged
  (`avoid_print`), masked in UI (`hasApiKey` pattern already used by backend), prefer `apiKeyEnv` over raw `apiKey`.
- Health/capabilities: supervisor readiness = `GET /api/health` 200 + `status == online`, reusing existing
  `EngineController` polling semantics rather than a second health system.
- SSE contract unchanged (`data: {"type","data"}` envelope; `token|chunk|delta`, `fallback_triggered`,
  `plan_approval_required`, `approval_required`, `handoff_triggered`, `guardrail_triggered`).

## 7. Decisions Needed at Approval

1. **Node bundling timing:** 1a system-Node spawn for private beta now, 1b bundled Node for public beta (recommended),
   or bundle immediately (slower start, larger app ~+50–80MB).
2. **Distribution:** Developer ID + notarized DMG (recommended; sandbox=false already set) vs local-only builds for now.
3. **Cross-repo edits:** Backend changes land in `~/Developer/Company/wafa-architect-ai` — confirm that repo is the
   canonical backend to modify (no other backend copy should be edited).

## 8. Testing Plan (gate after every phase, inside `wafa_architect_ai/` unless noted)

1. `flutter analyze` → 0 issues. `flutter test` → all pass (85 today + new supervisor/discovery tests).
2. Backend (its repo): `npm run typecheck && npm run smoke` → pass; smoke extended for `/api/models/discover` with a stub provider.
3. Live verification (manual checklist mapped to `docs/project.md` Dream Verification):
   fresh launch with engine **not** running → app auto-starts it → health online in TitleBar → add Ollama (discovery)
   and one custom provider (fetch-all → register 2 models w/ tier+reasoning) → models in selector + roles matrix →
   test-ping each → `fastMode` prompt streams <1s, no duplicate text → `/plan` → approve → lanes/handoffs →
   worktree create/merge/cleanup → backlog pause/resume → quit app → engine process gone (no orphan on :3333).
4. `flutter build macos --debug` for every phase touching shell/native/supervisor code; `flutter run -d macos` for Phase 1/5 checks.
5. Zero-mock audit re-run: `grep -rn Mock lib` shows no repositories (test fakes exempt); no `Timer`-based fake progress added.

## 9. Expected Outcome

- A stranger installs the app, launches it, and reaches a working multi-provider chat with **zero terminal steps** —
  the quota/cost wedge is demonstrable in the first session (local Ollama default, any-provider add, 429 failover).
- Phases 0–4 convert the already-wired UI/backend from "manually verified by owner" to
  repeatably verified (contract table + live checklist + gated e2e tests), without rebuilding screens or adding breadth.
- Phase 5 yields a notarized beta DMG; Windows/Linux, cloud sync, team features, and MCP/Brain/Flutter-Tools depth
  remain explicitly post-v1 per the confirmed intent.

**Next step:** explicit approval of this plan (and §7 decisions) → Phase 0 begins. No code changes before approval.
