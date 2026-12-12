# Intent — Freelance Revenue Pipeline

Confirmed via interview-me (2026-12-11). This is the source of truth for what
the Freelance feature must become; specs and implementation plans consume it.

## Statement of Intent

- **Outcome:** A Freelance pipeline that finds high-budget Upwork jobs from
  real (payment-verified) clients and spends your Connects only where the
  chance of a meeting/reply justifies it.
- **User:** Sajedul Islam Rakib — Flutter/backend freelancer aiming to build
  monthly income for his family.
- **Why now:** Profile and Connects are ready, but there's no system to spot
  $10k-tier targets early and vet them before spending.
- **Success:** Monthly earnings progressing toward **$10k**, with Connects
  spent on shortlist-worthy applications — proposals tailored enough to earn
  the meeting where the user convinces the client.
- **Constraint:** Connects are finite money; public Upwork feeds are
  bot-walled, so job discovery needs keyed API access and must rank by
  budget + client trust, not just keywords.
- **Out of scope:** Auto-submitting proposals, fake/generated listings,
  low-budget filler work, and replacing the user's judgment in the meeting
  (that part is his strength).

## How we got here (interview trail)

- Initial hypothesis (40%): time-saving productivity tool. User corrected:
  time saved matters, but **revenue is the driver**.
- User revealed the real stakes: no income today; freelance work funds his
  family. Starting point is ready (profile + Connects), so the blocker is
  *where to spend*, not *whether he can apply*.
- The pipeline's core job = **Connects-saving filter**: ranked, client-vetted
  matches worth spending on.
- User targets **highest-budget projects**; once a meeting happens, he can
  convince the client. So filtering optimizes for budget tier + client trust
  (payment-verified, real brief), and proposal quality optimizes for earning
  the meeting — not for negotiating budget down.

## Implications for the build (downstream, not decided here)

- Ranking signals: budget tier, payment verification, client history,
  posting freshness (early-applicant advantage), brief specificity.
- Connects economics view: estimated spend-to-apply vs. expected value.
- Discovery requires the keyed Upwork API (GraphQL search); public RSS is
  bot-walled (verified 2026-12-11) — the backend returns an honest 502 until
  a key is configured.
- Proposal drafting happens through the existing chat pipeline with the
  user's coding-style context; submission stays manual by design.
