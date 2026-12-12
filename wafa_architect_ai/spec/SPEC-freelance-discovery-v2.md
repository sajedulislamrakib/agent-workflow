# Spec Delta: Freelance Discovery Without API Approval — V2

Status: proposed (pending human approval)
Parent spec: `spec/SPEC-freelance-pipeline.md` (V1, shipped)
Intent source: `docs/intent/freelance-revenue-pipeline.md`

## Objective

Remove the Upwork API-approval blocker from job discovery. The user has no
Upwork earnings yet, so keyed GraphQL access is unavailable; discovery must
work today through two permission-free channels that feed the **existing**
V1 ranking + drafting pipeline unchanged:

1. **Gmail-alert ingestion** — jobs parsed from Upwork saved-search alert
   emails in the user's already-connected Gmail.
2. **Browse-and-capture web pane** — an embedded `webview_flutter` WKWebView
   where the user browses Upwork manually (their own session; the app never
   sees credentials, never automates clicks/submits) and taps
   "Send this job to pipeline" to capture title/budget/client into the ranker.

The keyed GraphQL path stays as an optional third source when/if a token is
approved. Ranking (`freelanceJobRank`), floor split, job cards, and
cover-letter drafting are **unchanged**.

## Current Behavior (V1, shipped)

- `FreelanceController.searchJobs()` calls only the keyed GraphQL endpoint;
  unkeyed → honest 502 error state ("Paste your Upwork API key").
- Disconnected state is a dead end: single API-key field, no action possible.
- Backend `GET /api/integrations/upwork/jobs` 502s without a stored token.
- Live probe (2026-12-12): user's Gmail contains exactly 1 Upwork email —
  alert volume depends on the user creating saved searches first.

## New Behavior

### Source 1 — Gmail alerts (backend)
- New route `GET /api/integrations/upwork/alerts` reusing `validAccessToken()`
  + `googleGetJson()`: Gmail search `from:upwork.com newer_than:7d`, fetch
  full bodies via `extractGmailBody()`, parse job blocks (title, budget,
  client hints, apply URL) with tolerant regex extraction.
- Maps to the **same `UpworkJob` JSON contract** as GraphQL (`budgetMaxUsd`,
  `budgetMinUsd`, `clientPaymentVerified`, `connectsCost`, `postedAt`, `url`);
  unparseable fields → null/false, **never invented**. Budget missing →
  job still returned, ranks by freshness (null budget = -1 in comparator).
- If Google is not connected → honest 502 with "Connect Google Workspace in
  the Productivity portal" guidance. Parser gets fixture tests against
  recorded alert-email shapes (incl. the real Enterprise-invite shape).

### Source 2 — Browse & capture (Flutter only)
- New `webview_flutter` dependency (official plugin; WKWebView on macOS).
- New `UpworkCapturePane`: embedded WebView defaulting to an Upwork search
  URL; user signs in with their own session inside the pane (app stores no
  credentials, injects no automation).
- "Send this job to pipeline" runs extraction JS
  (`runJavaScriptReturningResult`) pulling title/budget/client/description
  from the rendered page → builds an `UpworkJob` (source: capture) → merges
  into the ranked list → drafting works identically.
- Extraction failure → honest error toast ("Couldn't read this page — paste
  the job link instead"), never a fabricated job.

### Controller merge
- `searchJobs()` fetches all available sources (GraphQL if keyed, Gmail
  alerts if Google connected), dedupes by job URL/id, then applies the
  existing `rankAndSplitJobs`. A failing source never sinks the others.
- `FreelanceDisconnected` becomes `FreelanceReady(empty)`-capable: the
  disconnected screen offers three paths — *Use Gmail alerts* (explains
  Google connection + saved-search setup), *Browse & capture*, and the
  existing optional API-key field. No dead end.

### User setup steps (documented in-app, not code)
- Create saved searches on upwork.com (Flutter / React Native / Next.js /
  Node, budget floor applied) with instant/daily email alerts.
- Apply for Upwork developer API access in parallel (background track).

## Success Criteria

1. With Google connected and ≥1 saved-search alert email present,
   `GET /api/integrations/upwork/alerts` returns tracker-shaped jobs
   (tolerant split, no fabricated budget/client values).
2. Portal search merges alert jobs into the ranked list using the unchanged
   comparator; below-floor + unknown-budget sections render honestly.
3. With neither Google nor API key, the portal shows the three-path ready
   state — never a dead-end error.
4. Capture pane: user browses a real job page, taps capture, job appears in
   the ranked list and drafts a cover letter through the existing pipeline.
5. GraphQL path regression-free: keyed search still works; `npm test` green.
6. `flutter analyze` 0 · full test suite green · `scripts/verify.sh` ALL GATES.

## Boundaries (deltas from V1)

- **Always:** unchanged ranking/drafting; tolerant parsing (nulls over guesses);
  per-source failure isolation; manual submission on Upwork.
- **Ask first:** adding `webview_flutter` dependency.
- **Never:** automated browsing/clicking/submitting with a stored session;
  storing Upwork credentials; scraping behind login with automation;
  inventing budget/client/Connects values in any source.

## Out of Scope (Deferred)

- Auto-submit / Connects spending from app (intent excludes; submission manual)
- Scheduled/background alert polling (manual refresh in V2)
- Other job boards (RemoteOK etc.) — separate delta if pursued
