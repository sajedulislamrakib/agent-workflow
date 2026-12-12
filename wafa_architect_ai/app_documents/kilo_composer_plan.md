# Plan: Kilo-style Composer (mode menu, provider-rail model picker, approval mode, queue, token footer)

**Status:** AWAITING APPROVAL (per AGENTS.md §9 — no code changes until approved)
**Date:** 2026-12-11
**Spec authority:** `/Users/sajedulislamrakib/Developer/Company/wafa-architect-ai/docs/BACKEND_API_SPEC_WITH_RESPONSES.md` (read in full)

## Purpose

Rebuild the bottom `SmartComposer` to match the Kilo composer in the reference screenshots, wired to real backend contracts — no fake states:

1. **Mode selector** (Code / Plan / Ask / Debug menu, screenshot 1)
2. **Inline model picker** with provider rail (★/gateway/InferX/OpenRouter/Token Harbor), search, ★ favorites, and an **Effort** footer (screenshot 2)
3. **Approval segmented control** (Manual / Queue) next to Stop (screenshot 2)
4. **Queue-ahead**: while streaming, "Send" becomes "Queue" — the prompt is queued client-side and auto-sent when the current turn finishes (no backend queue endpoint exists; this is honest client behavior, clearly labeled)
5. **Footer strip**: `Local · main` (workspace · git branch) + `↑ input ↓ output $cost` from `token_usage` SSE frames / `GET /api/analytics/usage`
6. **Slash-command palette**: typing `/` in the composer lists the 10 backend commands from `GET /api/commands`; selecting one prefixes the prompt (backend already routes them server-side)

Out of scope: voice input (`POST /api/voice/transcribe` — separate feature), changing title-bar selector (it stays; composer picker reuses the same controller state).

## Backend contracts used (spec § refs)

| UI element | Contract | Notes |
|---|---|---|
| Mode = Ask | `fastMode: true` in `POST /api/chat/stream` (spec §2.3) | Instant path; existing wiring |
| Mode = Code/Plan/Debug | Prefix message with `/architect`, `/plan`, `/debug` (spec §2.8, §3.4 `command_routed`) or plain agentic prompt | Server routes by command; no new endpoint |
| Model picker select | `POST /api/models/select {modelId\|null}` (spec §2.5) | Existing `ModelRouterController.selectModel` |
| Effort footer | `PUT /api/agents/roles/supervisor {reasoningEffort}` (spec §2.5) | Supervisor effort feeds `model_routed.reasoningEffort` (spec §3.4) |
| Favorites ★ | Local-only set (existing `favoriteModelIds` in title-bar popover) | Shared between title-bar + composer picker |
| Slash palette | `GET /api/commands` → 10 commands (spec §2.8) | New read-only fetch in `data/`; cached, falls back to built-in list offline |
| Approval Manual/Queue | Manual = current gate behavior (`approval_required` → card, `POST /api/approvals/:id/resolve`, spec §2.11). Queue = client preference: auto… **no** — Queue pref persists and is surfaced; actual auto-resolve still requires user click unless server `autoApprove` — see "Open questions" | Honest scope: preference toggle + pending-approval badge count (`GET /api/approvals/pending`) |
| Token footer | `token_usage` SSE frame (spec §3.4) accumulated per session + `GET /api/analytics/usage?sessionId=` totals (spec §2.8) | Display only |
| Git branch | Local `git branch --show-current` via existing workspace repo (already have `WorktreeInfo` from project open, spec §2.12) | No new endpoint |

## New files

| File | Purpose |
|---|---|
| `lib/features/chat/presentation/composer_mode_menu.dart` | Mode selector button + popup menu (Code/Plan/Ask/Debug), design-system styled |
| `lib/features/chat/presentation/composer_model_picker.dart` | Provider-rail picker: left rail (★, grouped providers w/ avatar initials), search field, grouped rows + star toggles, Effort footer dropdown (Auto/Low/Med/High) |
| `lib/features/chat/presentation/composer_slash_menu.dart` | `/` command palette anchored above composer (overlay portal, keyboard navigable ↑↓ Enter/Esc) |
| `lib/features/chat/presentation/composer_queue_strip.dart` | Queued prompt chips + footer strip (`Local · main`, token/cost) |
| `lib/features/chat/domain/composer_models.dart` | `ComposerMode` enum (+ command prefix mapping), `SlashCommandItem` model, `ComposerQueueItem` |
| `lib/features/chat/application/composer_queue_controller.dart` | Client queue: holds next prompts while streaming, drains on `isStreaming → false`; persisted in-memory only (session-scoped) |
| `lib/features/engine/data/remote_commands_repository.dart` | `GET /api/commands` via existing Dio client; `Either<Failure, List<SlashCommandItem>>`; fallback to bundled 10 |
| `test/composer_kilo_test.dart` | Widget tests: mode menu select/prefix, picker rail filter + star + effort, queue drain, slash palette filter/apply, footer tokens render |

## Updated files

| File | Change |
|---|---|
| `lib/features/chat/presentation/smart_composer.dart` | Bottom bar: `+` attach, mode menu, model picker trigger (display label + effort), approval segmented + Queue/Stop on right; slash palette overlay; footer strip row; Send→Queue while streaming. Keeps Enter/Shift+Enter/⌘Enter semantics |
| `lib/features/chat/presentation/chat_canvas.dart` | Passes queue controller + mode/model/effort state into composer; drains queue into `onSendPrompt` on stream end |
| `lib/features/chat/application/chat_controller.dart` | Expose session token totals from `token_usage` frames (already parsed in handlers — surface via `ChatStreamState`) |
| `lib/features/engine/data/engine_config.dart` | Add `commands` endpoint path + payload keys (single source per AGENTS.md §8) |
| `lib/features/engine/domain/agent_repository.dart` | (if needed) no signature change — mode maps to existing `fastMode`/prefix |
| `lib/features/shell/presentation/shell_canvas_pane.dart` | Wire queue controller provider; approval preference state (SharedPreferences via layout controller pattern) |
| `lib/features/shell/presentation/title_bar_context_popover.dart` | No behavior change; picker trigger label format aligned (`Provider: Label Effort`) |
| `test/settings_screen_test.dart` / `test/keyboard_shortcuts_test.dart` | Regression: composer changes must not break ⌘Enter/Esc/⌘F flows |

## Domain / Dio contracts

- **No new Dio imports** outside `data/` (AGENTS.md §8). `RemoteCommandsRepository` follows the existing `RemoteModelRouterRepository` pattern: `Dio` from `DioClientFactory`, `CancelToken` bound, `DioException → sealed Failure`.
- **Layer isolation:** `presentation/` consumes `ComposerQueueController` (NotifierProvider) + `ModelRouterController` state only.
- **Endpoint source:** add `ApiEndpoints.commands` in `engine_config.dart`; keep `TODO(confirm)` comments where spec is authoritative-live (spec is marked live-verified 2026-12-10, so no TODO needed for `/api/commands`).
- **Mock-first:** `MockCommandsRepository` fallback in tests; slash palette works offline with bundled list.

## Testing plan

1. `flutter analyze` — 0 issues (AGENTS.md §6 gate)
2. New `composer_kilo_test.dart`:
   - Mode menu: selecting Plan prefixes `/plan ` into input; Ask toggles fastMode
   - Model picker: rail shows providers from `groupModelsByProvider`; clicking filters; star toggles favorite; Effort dropdown calls `updateRole(supervisor, …)` (mock repo asserts payload)
   - Queue: while streaming, Send enabled as Queue; on stream end, queued prompt auto-sends (mock stream)
   - Slash palette: typing `/` shows commands; filter narrows; Enter applies prefix; Esc closes
   - Footer: renders `Local · main` + token totals after a mock `token_usage` frame
3. Full `flutter test` — expect 123 prior + new ≈ 130 passing; layout-safety at 1200×800 must stay overflow-free

## Open questions (need your call before coding)

1. **Approval "Queue" mode semantics:** Kilo's Queue auto-approves tool calls. Our backend gate (`approval_required`, spec §3.4) requires explicit resolve per item. Options:
   - **A (recommended):** Manual = today's card flow. Queue = preference that auto-resolves `delete_item`/`risky_command` gates with a 3s undo toast (client-side resolve via REST). Fast, but auto-approving deletes is dangerous.
   - **B:** Queue only queues *prompts* (no auto-approve); approval stays Manual always. Safest, less Kilo-like.
   - **C:** Queue auto-approves only `risky_command`, never `delete_item`.
2. **Effort scope:** footer Effort currently changes only the Supervisor role pin. OK, or should it fan out to all roles?

## Expected outcome

Composer visually matches screenshots 1–2 (mode menu, provider-rail model + effort picker, Manual/Queue + Stop, `Local · main` + token footer, `/` palette), every control wired to a verified spec contract, full analyze/test green. Title-bar selector and Settings pages untouched in behavior.
