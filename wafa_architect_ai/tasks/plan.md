# Implementation Plan: Freelance Revenue Pipeline — V1

Source spec: `spec/SPEC-freelance-pipeline.md` (approved 2026-12-11)
Intent: `docs/intent/freelance-revenue-pipeline.md`

## Overview

Four vertical slices: (1) pure-domain job ranking + richer `UpworkJob`,
(2) backend keyed GraphQL search replacing the bot-walled RSS stub (honest
502 preserved until a key exists), (3) ranked job cards with Connects-cost
economics in the portal UI, (4) end-to-end verification against a real key
when available. Default budget floor $1,500; multi-stack preset
(Flutter + React Native + Next.js + Node).

## Architecture Decisions

- Ranking is a pure function in `domain/` (budgetMax desc → payment-verified
  desc → postedAt asc) — deterministic, unit-testable, no I/O.
- Backend `upwork.service.ts` owns GraphQL client + token store (0600 file,
  mirroring `google-config.json`); route stays thin and keeps the honest-502
  contract when no key is configured.
- Flutter controller sorts via the domain comparator after fetch; the
  repository only parses — ranking never lives in data/presentation.
- Budget floor is a controller-level filter splitting the list at render
  ("below your floor" section), never a silent drop.

## Task List

### Phase 1: Domain ranking + model

- [ ] **Task 1: Extend `UpworkJob` + ranking comparator (XS)**
  - Acceptance: `budgetMaxUsd`, `budgetMinUsd`, `clientPaymentVerified`,
    `connectsCost` fields; `freelanceJobRank` orders budget desc → verified
    desc → postedAt asc; unit tests cover ties and floor split.
  - Verify: `flutter test test/freelance_ranking_test.dart`
  - Files: `lib/features/freelance/domain/upwork_job_models.dart`,
    `test/freelance_ranking_test.dart`
  - Dependencies: None

### Phase 2: Backend keyed search

- [ ] **Task 2: `upwork.service.ts` GraphQL search + token store (M)**
  - Acceptance: `POST /api/integrations/upwork/key` persists token (0600);
    `GET .../jobs?q=` calls GraphQL `jobsSearch` when keyed, maps to the
    job JSON contract (budgetMin/Max, paymentVerified, connectsCost);
    unkeyed → existing honest 502. Mocked-fetch service tests pass.
  - Verify: `npm run typecheck && npm test` in backend repo; live curl
    with a test key returns ranked real jobs.
  - Files: `src/services/upwork.service.ts` (new),
    `src/routes/integrations.routes.ts`, `src/services/upwork.service.test.ts`
  - Dependencies: None (parallel with Task 1; contract fixed by spec)

### Checkpoint: Domain + Backend
- [ ] Ranking tests green; backend typecheck + tests green; live jobs
  endpoint returns the spec contract shape (mocked or real key)

### Phase 3: Portal UI economics

- [ ] **Task 3: Ranked job cards + floor split + Connects cost (M)**
  - Acceptance: cards show budget range, verified badge, posted-ago,
    connects cost; list rendered in rank order; below-floor section
    collapsed by default; empty/error states honest (no fake listings).
  - Verify: `flutter test test/freelance_screen_test.dart` (new widget tests)
  - Files: `lib/features/freelance/presentation/freelance_screen.dart`,
    `job_card.dart` (new), `lib/features/freelance/application/freelance_controller.dart`,
    `lib/features/freelance/data/upwork_api_repository.dart`
  - Dependencies: Task 1

### Phase 4: Drafting polish + verification

- [ ] **Task 4: Cover-letter quality pass (S)**
  - Acceptance: drafted proposal names the client's problem + one matching
    past project (from coding-style context); copy-to-clipboard; expert
    note that submission stays manual.
  - Verify: widget test on cover-letter panel; manual live draft.
  - Files: `lib/features/freelance/application/freelance_controller.dart`,
    `cover_letter_panel.dart` (new)
  - Dependencies: Task 3

### Checkpoint: Complete
- [ ] `scripts/verify.sh` ALL GATES PASSED; macOS debug build; spec
  success criteria 1–6 checked with a real key (or 2–5 with honest 502)

## Risks and Mitigations

| Risk | Impact | Mitigation |
|------|--------|------------|
| Upwork GraphQL requires OAuth2 app approval (days) | Med | Ship ranking/UI against honest 502 first; service maps mocked fixtures; key plugs in later |
| GraphQL schema drift breaks mapping | Med | Contract tests on recorded fixture; tolerant parser (missing fields → nulls) |
| Connects cost unavailable in search API | Low | Fall back to category default with "estimate" label; never invent exactness |

## Open Questions

- None blocking. Budget floor $1,500 and multi-stack preset adopted as spec
  defaults (user approved spec without refinement).

---

# Addendum: Discovery V2 (no API approval needed)

Source delta spec: `spec/SPEC-freelance-discovery-v2.md`
Reason: user has $0 Upwork earnings; keyed GraphQL approval unavailable.
Two permission-free sources feed the unchanged V1 ranker/drafter:
(1) Gmail saved-search alert ingestion, (2) browse-and-capture web pane.
`webview_flutter` chosen (official plugin); unknown-budget jobs rank by
freshness with honest "not in email" labeling.

### Phase 5: Gmail-alert ingestion backend

- [ ] **Task 5: `/upwork/alerts` route + tolerant parser (M)**
  - Acceptance: `from:upwork.com newer_than:7d` search via existing
    `validAccessToken()`/`googleGetJson()`; `extractGmailBody()` parse →
    jobs in V1 JSON contract; missing fields null, never invented;
    unconnected Google → honest 502 guidance; fixture tests incl. real
    Enterprise-invite email shape.
  - Verify: `npm run typecheck && npm test`; live curl with connected
    Google returns real alert jobs (or honest empty).
  - Files: `src/routes/integrations.routes.ts`,
    `src/services/upwork-alerts.service.ts` (new, parser pure+tested),
    `src/services/upwork-alerts.service.test.ts`
  - Dependencies: None

### Phase 6: Controller merge + ready state

- [ ] **Task 6: Source merge in `FreelanceController` (M)**
  - Acceptance: `searchJobs()` merges GraphQL (if keyed) + alerts (if
    Google connected), dedupes by URL/id, per-source failures isolated;
    new repo methods `searchAlertJobs()`; disconnected screen shows three
    paths (Gmail alerts / Browse & capture / optional API key) — no dead end.
  - Verify: `flutter test test/freelance_screen_test.dart` (updated +
    new merge/ready-state cases)
  - Files: `lib/features/freelance/domain/upwork_repository.dart`,
    `lib/features/freelance/data/upwork_api_repository.dart`,
    `lib/features/freelance/application/freelance_controller.dart`,
    `lib/features/freelance/presentation/freelance_screen.dart`,
    `lib/core/network/api_endpoints.dart`
  - Dependencies: Task 5

### Checkpoint: Alerts live
- [ ] Real alert jobs appear ranked in portal after user creates saved
  searches; unkeyed GraphQL path regression-free

### Phase 7: Browse-and-capture pane

- [ ] **Task 7: `webview_flutter` capture pane (M)**
  - Acceptance: WKWebView pane on upwork.com search; user browses with own
    session (no credential storage, no automation); "Send this job to
    pipeline" extracts title/budget/client/description via
    `runJavaScriptReturningResult` → `UpworkJob(source: capture)` merged
    into ranked list; extraction failure → honest toast, no fake job.
  - Verify: `flutter analyze` 0; widget test for pane chrome/capture states;
    manual: capture one real job page → appears ranked → drafts.
  - Files: `pubspec.yaml` (+`webview_flutter`),
    `lib/features/freelance/presentation/upwork_capture_pane.dart` (new),
    `lib/features/freelance/application/freelance_controller.dart`
  - Dependencies: Task 6

### Checkpoint: Complete (V2)
- [ ] `scripts/verify.sh` ALL GATES PASSED · macOS debug build · delta spec
  criteria 1–6 · user steps documented in-app (saved searches, alerts)

## V2 Risks and Mitigations

| Risk | Impact | Mitigation |
|------|--------|------------|
| Alert email templates vary; parser misses fields | Med | Tolerant extraction; fixture tests incl. real email; unknown budget ranks by freshness, labeled honestly |
| User has alerts off / no saved searches (live probe: 1 email ever) | Med | In-app setup guidance in ready state; capture pane works regardless |
| WebView extraction breaks on Upwork DOM changes | Low | Defensive JS with multiple selectors; honest failure toast; paste-link fallback stays available via alerts path later |
