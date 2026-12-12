/// A freelance opportunity surfaced by the Upwork agent (Portal 4),
/// with the economics fields the ranking + cards need.
class UpworkJob {
  const UpworkJob({
    required this.id,
    required this.title,
    required this.description,
    required this.budget,
    required this.postedAt,
    this.url,
    this.budgetMaxUsd,
    this.budgetMinUsd,
    this.clientPaymentVerified = false,
    this.connectsCost,
    this.source = JobSource.api,
  });

  final String id;
  final String title;
  final String description;

  /// Human-readable budget label from the API (e.g. "$3,000 fixed").
  final String budget;
  final DateTime postedAt;
  final String? url;

  /// Numeric budget ceiling in USD — the primary rank key. Null when the
  /// API did not expose a parseable budget (ranks below scored jobs).
  final double? budgetMaxUsd;

  /// Numeric budget floor in USD (range low end), when known.
  final double? budgetMinUsd;

  /// Whether the client has a verified payment method on Upwork.
  final bool clientPaymentVerified;

  /// Estimated Connects cost to submit a proposal, when the API exposes
  /// it. Null = unknown (UI shows no cost rather than inventing one).
  final int? connectsCost;

  /// Which discovery channel surfaced this job (V2).
  final JobSource source;

  /// True when this job meets the user's budget floor (spec default $1,500).
  bool meetsFloor(double floorUsd) =>
      budgetMaxUsd != null && budgetMaxUsd! >= floorUsd;
}

/// Discovery channel that produced a job (V2 delta spec).
enum JobSource {
  /// Keyed GraphQL search (V1).
  api,

  /// Parsed from a Gmail saved-search alert email (V2).
  gmailAlert,

  /// Captured from the browse pane by the user (V2).
  capture,
}

extension JobSourceLabels on JobSource {
  String get label => switch (this) {
    JobSource.api => 'Upwork API',
    JobSource.gmailAlert => 'Gmail alert',
    JobSource.capture => 'Captured in browser',
  };
}

/// Default budget floor in USD (spec: $1,500 — targets the $10k/month goal).
const double kDefaultBudgetFloorUsd = 1500;

/// Deterministic job rank (Intent: Connects-saving pipeline):
/// budget ceiling desc → payment-verified desc → freshest first.
/// Pure — no I/O; ties keep input order (stable sort by caller).
int freelanceJobRank(UpworkJob a, UpworkJob b) {
  final aMax = a.budgetMaxUsd ?? -1;
  final bMax = b.budgetMaxUsd ?? -1;
  final byBudget = bMax.compareTo(aMax);
  if (byBudget != 0) return byBudget;

  final byTrust = (b.clientPaymentVerified ? 1 : 0).compareTo(
    a.clientPaymentVerified ? 1 : 0,
  );
  if (byTrust != 0) return byTrust;

  // Freshest first: later postedAt ranks higher.
  return b.postedAt.compareTo(a.postedAt);
}

/// Sorts [jobs] into rank order and splits at [floorUsd]: jobs at/above the
/// floor first (ranked), the rest after (still ranked, shown collapsed).
({List<UpworkJob> above, List<UpworkJob> below}) rankAndSplitJobs(
  List<UpworkJob> jobs, {
  double floorUsd = kDefaultBudgetFloorUsd,
}) {
  final sorted = [...jobs]..sort(freelanceJobRank);
  final above = <UpworkJob>[];
  final below = <UpworkJob>[];
  for (final job in sorted) {
    (job.meetsFloor(floorUsd) ? above : below).add(job);
  }
  return (above: above, below: below);
}

/// Freelance portal UI state. Sealed for exhaustive switching.
sealed class FreelanceState {
  const FreelanceState();
}

/// Upwork is not connected yet.
class FreelanceDisconnected extends FreelanceState {
  const FreelanceDisconnected();
}

/// Ready to discover: capture pane + (optional) alert/keyed sources.
/// Replaces the old dead-end disconnected state (V2).
class FreelanceReady extends FreelanceState {
  const FreelanceReady();
}

/// Job search in flight.
class FreelanceSearching extends FreelanceState {
  const FreelanceSearching();
}

/// Connected; job list loaded (possibly empty).
class FreelanceConnected extends FreelanceState {
  const FreelanceConnected({
    required this.jobs,
    this.coverLetterDraft,
    this.aboveFloorCount,
  });

  /// Ranked jobs: above-floor first, then below-floor (see [rankAndSplitJobs]).
  final List<UpworkJob> jobs;

  /// How many leading jobs meet the budget floor. Null = unsplit list.
  final int? aboveFloorCount;

  final String? coverLetterDraft;
}

/// Search or drafting failed.
class FreelanceError extends FreelanceState {
  const FreelanceError({required this.message});

  final String message;
}
