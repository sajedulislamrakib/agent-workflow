# Spec: Freelance Revenue Pipeline — V1

Status: proposed (pending human approval)
Intent source: `docs/intent/freelance-revenue-pipeline.md` (confirmed 2026-12-11)

## Objective

Turn the Freelance portal into a Connects-saving revenue pipeline: discover
high-budget Upwork jobs from real (payment-verified) clients, rank them so
only shortlist-worthy applications spend Connects, and draft tailored
proposals that earn the meeting where the user (Sajedul Islam Rakib —
Flutter/backend freelancer, profile + Connects ready) convinces the client.

Success looks like monthly earnings progressing toward **$10k**, with every
Connect spent on a vetted, high-budget target — never on filler.

User stories:
- "As Sajedul, I open the Freelance portal and see jobs ranked by budget +
  client trust, freshest first, so I never miss a $10k-tier posting."
- "As Sajedul, I see each job's estimated Connects cost and why it ranked
  where it does, so I spend deliberately."
- "As Sajedul, I select a job and get a tailored cover letter via the chat
  pipeline that names their problem and one matching past project."
- "As Sajedul, when discovery is unavailable (no API key), I see exactly
  what to configure — never fake listings."

## Tech Stack

- Flutter macOS (Riverpod `NotifierProvider`, Dio SSE) — existing client
- Node.js/TypeScript engine on `localhost:3333` — existing backend
- Upwork GraphQL jobs search via keyed API (OAuth2 developer app)
- Anthropic/OpenRouter via existing model router for proposal drafting

## Commands

- Build: `flutter build macos --debug`
- Test (Flutter): `flutter test`
- Test (Backend): `npm run typecheck && npm test` (in `~/Developer/Company/wafa-architect-ai`)
- Lint: `flutter analyze` (must be 0 issues)
- Dev: `flutter run -d macos` + `node dist/server.js` (or `npx tsx src/server.ts`)

## Project Structure

```
lib/features/freelance/
  domain/        upwork_job_models.dart (UpworkJob + ranking fields)
                 upwork_repository.dart (search, cover-letter, config)
  data/          upwork_api_repository.dart (Dio → /api/integrations/upwork/*)
  application/   freelance_controller.dart (probe, search, draft via chat)
  presentation/  freelance_screen.dart, job_card.dart, cover_letter_panel.dart

~/Developer/Company/wafa-architect-ai/src/
  routes/integrations.routes.ts   (add jobs GraphQL search; keep 502-honest fallback)
  services/upwork.service.ts      (NEW: GraphQL client, token store, ranking)
```

## Code Style

Conventions inherited from AGENTS.md (clean architecture, `Either<Failure, T>`,
sealed UI states, `WafaTheme` tokens only, widgets ≤250 lines). Ranking must
be a pure function in `domain/` — testable without Dio or Flutter:

```dart
/// Deterministic job rank: budget tier dominates, trust breaks ties,
/// freshness breaks remaining ties. Pure — no I/O, no clocks beyond postedAt.
int freelanceJobRank(UpworkJob a, UpworkJob b) {
  final byBudget = b.budgetMaxUsd.compareTo(a.budgetMaxUsd);
  if (byBudget != 0) return byBudget;
  final byTrust = (b.clientPaymentVerified ? 1 : 0)
      .compareTo(a.clientPaymentVerified ? 1 : 0);
  if (byTrust != 0) return byTrust;
  return a.postedAt.compareTo(b.postedAt);
}
```

## Testing Strategy

- Unit: ranking comparator (budget/trust/freshness ordering, ties stable)
- Unit: `UpworkApiRepository` JSON parsing against recorded GraphQL fixture
- Widget: Freelance screen states (disconnected w/ key field, searching,
  ranked list, honest error with config guidance, cover-letter panel)
- Backend: `upwork.service` search mapping with mocked fetch; config
  endpoint round-trip (0600 perms, secret never echoed)
- Manual live: real Upwork key → search returns ranked real jobs

## Boundaries

- **Always:** Rank purely in `domain/`; show cost-to-apply on every job;
  surface backend errors verbatim (never fabricate listings); keep proposal
  submission manual; run `verify.sh` before declaring done.
- **Ask first:** Adding dependencies; requesting new Upwork scopes; changing
  the cover-letter prompt contract with the chat pipeline.
- **Never:** Auto-submit proposals; store the Upwork token outside the 0600
  config store; log API keys/tokens; render mock job data.

## Success Criteria

1. With a valid Upwork key saved in-app, `GET /api/integrations/upwork/jobs`
   returns ≥1 real job sorted by the rank comparator (budget desc).
2. Each job card shows: budget range, client payment-verified badge (or its
   absence), posted-ago, and estimated Connects cost to apply.
3. Jobs below the user's budget floor (default $1,500 — configurable) are
   collapsed under a "below your floor" divider, never hidden silently.
4. Without a key (or on API failure), the portal shows the backend's honest
   message + "paste your key" guidance — zero fabricated listings.
5. "Draft cover letter" streams a tailored proposal through the existing
   chat pipeline and renders it in the panel with copy-to-clipboard.
6. `flutter analyze` 0 · full test suite green · backend typecheck clean.

## Out of Scope (Deferred)

- Auto-submitting proposals (explicitly excluded by intent; submission is manual)
- Scheduled/background job polling — V2 (needs Connects-burn guardrails first)
- Application outcome tracking (replies/interviews per proposal) — V2
- Multi-platform discovery (Toptal, Contra, direct outreach) — V2
- Cover-letter A/B variants — V2

## Open Questions

1. **Budget floor:** $1,500 default — right for the $10k/month target, or
   lower (e.g. $500) while income is ramping?
2. **Upwork API access:** Developer app approval can take days. Interim:
   ship ranking + honest 502 now, keyed search when approved? (Recommended)
3. **Stack filter preset:** default search queries = Flutter + React Native +
   Next.js + Node (your profile) — confirm, or start single-stack?
