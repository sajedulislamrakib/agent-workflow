# Kilo-Style Composer (Reuse-Core)

## Problem Statement

How might we give the daily-driver — and future teammates — one composer that controls mode, model+effort, prompt queue, and approvals against real backend contracts, while reusing the existing picker instead of forking it?

## Recommended Direction

**A1 — Shared picker, slash-as-mode, badge-not-toggle approval.** Extract the title-bar `_ModelSelectorMenu`
(`lib/features/shell/presentation/title_bar_context_popover.dart:173`) into a parameterized shared widget
(models, activeId, favorites, callbacks) rendered by both the title-bar trigger and a new composer trigger.
Provider grouping/search/favorites stay single-sourced via `groupModelsByProvider()` and
`ModelRouterController`; selection still fires `POST /api/models/select` (spec §2.5).

Mode has **one source of truth**: the `/` slash palette (`GET /api/commands`, spec §2.8). Picking `/plan`,
`/debug`, etc. sets composer mode state (command prefix); Ask maps to `fastMode` instant path (§2.3);
Code is the plain agentic path. The mode menu in the bar merely reflects/opens that same palette entry —
no separate enum that can drift from the sent payload (the current `/ask` special-case in
`smart_composer.dart:117` is exactly this drift).

Approvals get **no Manual/Queue toggle**: never-auto-approve was chosen, so a toggle that changes nothing
dangerous is dishonest UI. Instead the bar shows a pending-approval badge (count from
`approvalsControllerProvider`, `GET /api/approvals/pending` §2.11) that scrolls to the existing gate card;
resolution stays explicit via `POST /api/approvals/:id/resolve`.

While streaming, Send becomes Queue backed by a **single-draft slot** (per B6): type ahead, see one queued
chip, auto-send on stream end. Effort footer in the picker edits the **Supervisor** pin only
(`PUT /api/agents/roles/supervisor`, §2.5). Footer strip shows `Local · <branch>` and session token/cost
totals from `token_usage` frames (§3.4) / `GET /api/analytics/usage` (§2.8).

## Key Assumptions to Validate

- [ ] `_ModelSelectorMenu` extracts cleanly (stack row + favorites callbacks parameterized) with
  `test/provider_models_test.dart` popover tests passing unchanged — *test: run suite pre/post extraction*
- [ ] Slash-prefix modes compose with `fastMode` without double-routing — *test: mock-stream widget test
  asserting payload (`fastMode`/prefix) per mode selection*
- [ ] Composer picker portal and slash palette portal never fight focus — *test: open picker, press Esc,
  open `/`, navigate ↑↓, Enter applies; only one overlay visible at a time*
- [ ] Single-draft queue drains exactly once on `isStreaming → false` (no duplicate send on rebuild) —
  *test: fake stream test with two queued drafts, second stays queued*
- [ ] Offline fallback: bundled 10-command list renders identically when `GET /api/commands` fails —
  *test: repository failure fake*

## MVP Scope

**In:**
- Shared model picker extracted; composer trigger shows `Provider: Label · Effort`, opens same menu
  (provider rail grouping, search, ★ favorites, Supervisor effort footer)
- Mode reflected from slash palette: Code (plain) / Plan (`/plan`) / Ask (`fastMode`) / Debug (`/debug`)
- `/` command palette from `GET /api/commands` with bundled offline fallback (keyboard ↑↓/Enter/Esc)
- Pending-approval badge in composer bar (count; tap → gate card) — no auto-approve, ever
- Single-draft queue: Send→Queue while streaming, auto-send on stream end, clear-on-stop (Esc)
- Footer strip: workspace name · git branch · session ↑tokens ↓tokens $cost

**Out (MVP):** multi-item queue strip, effort fan-out to all roles, unified ⌘K+`/`+`@` registry (Phase-2 C),
voice input (`POST /api/voice/transcribe`), pixel-faithful Kilo rail avatars, settings-page changes.

## Not Doing (and Why)

- **Separate `composer_model_picker.dart` (plan.md v1)** — forks grouping/favorites/search; drift guaranteed
- **Manual/Queue approval toggle** — user chose never-auto-approve; a no-op toggle is dishonest UI
- **Composer-local effort editor for all roles** — editing already lives in Settings → Specialist Agent Roles
  (with search picker, shipped); composer edits Supervisor only, reads come from the same pin
- **Multi-item queue strip** — 90% of value is "don't lose my typed thought mid-stream"; one slot delivers it
- **Mode enum duplicating command prefixes** — single `/`-palette source prevents fastMode/prefix drift
- **Kilo pixel parity (gateway/InferX rail icons, exact spacing)** — functional parity was the chosen goal;
  avatar initials + grouping suffice

## Open Questions

- Branch name source when not a git repo: show `—` or hide segment? (decide during impl; `WorktreeInfo` §2.12
  already surfaces branch for the active project)
- Should `@` mentions migrate into the slash overlay (unified-composer direction C) in a follow-up, or stay
  as the attach menu? — deferred; revisit after MVP lands

## Provenance

- Refined from `plan.md` (archived → `app_documents/kilo_composer_plan.md`) via idea-refine, 2026-12-11
- User locks: solo-now/team-later · functional parity · never auto-approve · Supervisor effort · slash in MVP
  · Direction A (Reuse-core)
- Backend authority: `BACKEND_API_SPEC_WITH_RESPONSES.md` (live-verified 2026-12-10)
