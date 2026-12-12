# Tasks: Freelance Revenue Pipeline — V1

- [x] Task 1: Extend `UpworkJob` (budgetMin/MaxUsd, clientPaymentVerified,
      connectsCost) + pure `freelanceJobRank` comparator + unit tests
  - Acceptance: rank orders budget desc → verified desc → postedAt asc; ties stable
  - Verify: `flutter test test/freelance_ranking_test.dart`
  - Files: `lib/features/freelance/domain/upwork_job_models.dart`, `test/freelance_ranking_test.dart`

- [x] Task 2: Backend `upwork.service.ts` — GraphQL jobsSearch + 0600 token
      store; route keeps honest 502 when unkeyed
  - Acceptance: keyed → real mapped jobs; unkeyed → 502 with guidance; mocked-fetch tests green
  - Verify: `npm run typecheck && npm test` (backend repo)
  - Files: `src/services/upwork.service.ts`, `src/routes/integrations.routes.ts`

## Checkpoint: Domain + Backend
- [x] Ranking tests green · backend typecheck/tests green · jobs endpoint returns spec contract

- [x] Task 3: Ranked job cards (budget range, verified badge, posted-ago,
      Connects cost) + below-floor ($1,500) collapsed section
  - Acceptance: list in rank order; floor section collapsed; honest empty/error states
  - Verify: `flutter test test/freelance_screen_test.dart`
  - Files: `lib/features/freelance/presentation/freelance_screen.dart`, `job_card.dart`,
    `application/freelance_controller.dart`, `data/upwork_api_repository.dart`
  - Dependencies: Task 1

- [x] Task 4: Cover-letter quality pass — problem-specific + past-project
      reference; manual-submit note; copy action
  - Acceptance: draft names client problem + matching project; panel renders streamed draft
  - Verify: widget test + manual live draft
  - Files: `application/freelance_controller.dart`, `presentation/cover_letter_panel.dart`
  - Dependencies: Task 3

## Checkpoint: Complete
- [x] `scripts/verify.sh` ALL GATES PASSED · macOS debug build · spec criteria 1–6

---

# V2 — Discovery without API approval (`spec/SPEC-freelance-discovery-v2.md`)

- [x] Task 5: Backend `/upwork/alerts` — Gmail `from:upwork.com` search +
      tolerant parser service (nulls over guesses) + fixture tests
  - Acceptance: returns V1-contract jobs or honest 502 (Google unconnected)
  - Verify: `npm run typecheck && npm test` (backend) + live curl
  - Files: `src/routes/integrations.routes.ts`, `src/services/upwork-alerts.service.ts`,
    `src/services/upwork-alerts.service.test.ts`
  - Dependencies: None

- [x] Task 6: Controller merge (GraphQL-if-keyed + alerts-if-Google) with
      per-source isolation + dedupe; three-path ready state (no dead end)
  - Acceptance: ranked merged list; one source failing never sinks others
  - Verify: `flutter test test/freelance_screen_test.dart`
  - Files: `lib/features/freelance/domain/upwork_repository.dart`,
    `data/upwork_api_repository.dart`, `application/freelance_controller.dart`,
    `presentation/freelance_screen.dart`, `lib/core/network/api_endpoints.dart`
  - Dependencies: Task 5

## Checkpoint: Alerts live
- [ ] Real alert jobs ranked in portal (after user saved-search setup) · GraphQL path regression-free

- [x] Task 7: Browse-and-capture pane (`webview_flutter`, own-session browsing,
      JS extraction → pipeline; honest failure toast)
  - Acceptance: captured job lands in ranked list and drafts via existing pipeline
  - Verify: `flutter analyze` 0 + widget tests + manual capture of a real job page
  - Files: `pubspec.yaml`, `lib/features/freelance/presentation/upwork_capture_pane.dart`,
    `lib/features/freelance/application/freelance_controller.dart`
  - Dependencies: Task 6

## Checkpoint: Complete (V2)
- [ ] `scripts/verify.sh` ALL GATES PASSED · macOS debug build · delta criteria 1–6
