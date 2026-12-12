import 'package:flutter_test/flutter_test.dart';
import 'package:wafa_architect_ai/features/freelance/domain/upwork_job_models.dart';

UpworkJob _job({
  required String id,
  double? max,
  bool verified = false,
  required DateTime postedAt,
}) => UpworkJob(
  id: id,
  title: 'Job $id',
  description: 'desc',
  budget: max == null ? '—' : '\$${max.toInt()}',
  postedAt: postedAt,
  budgetMaxUsd: max,
  clientPaymentVerified: verified,
);

void main() {
  group('freelanceJobRank', () {
    final t1 = DateTime.utc(2026, 12, 11, 9);
    final t2 = DateTime.utc(2026, 12, 11, 12);
    final t3 = DateTime.utc(2026, 12, 11, 15);

    test('higher budget ranks first regardless of freshness', () {
      final big = _job(id: 'big', max: 10000, postedAt: t1);
      final small = _job(id: 'small', max: 800, postedAt: t3);
      expect(freelanceJobRank(big, small), lessThan(0));
      expect(freelanceJobRank(small, big), greaterThan(0));
    });

    test('payment-verified breaks budget ties', () {
      final verified = _job(id: 'v', max: 3000, verified: true, postedAt: t1);
      final unverified = _job(id: 'u', max: 3000, postedAt: t3);
      expect(freelanceJobRank(verified, unverified), lessThan(0));
    });

    test('freshest breaks remaining ties', () {
      final fresh = _job(id: 'fresh', max: 2000, verified: true, postedAt: t3);
      final stale = _job(id: 'stale', max: 2000, verified: true, postedAt: t1);
      expect(freelanceJobRank(fresh, stale), lessThan(0));
      expect(freelanceJobRank(stale, fresh), greaterThan(0));
    });

    test('missing budget ranks below any scored job', () {
      final scored = _job(id: 's', max: 100, postedAt: t1);
      final unscored = _job(id: 'n', postedAt: t3);
      expect(freelanceJobRank(scored, unscored), lessThan(0));
      expect(freelanceJobRank(unscored, scored), greaterThan(0));
    });

    test('identical jobs compare equal', () {
      final a = _job(id: 'a', max: 1500, verified: true, postedAt: t2);
      final b = _job(id: 'b', max: 1500, verified: true, postedAt: t2);
      expect(freelanceJobRank(a, b), 0);
    });
  });

  group('rankAndSplitJobs', () {
    final now = DateTime.utc(2026, 12, 11, 12);

    test(r'splits at the $1500 default floor, both sides ranked', () {
      final jobs = [
        _job(id: 'low', max: 400, postedAt: now),
        _job(id: 'high', max: 9000, postedAt: now),
        _job(id: 'mid', max: 2000, postedAt: now),
        _job(id: 'exact', max: 1500, postedAt: now),
      ];
      final split = rankAndSplitJobs(jobs);
      expect(split.above.map((j) => j.id), ['high', 'mid', 'exact']);
      expect(split.below.map((j) => j.id), ['low']);
    });

    test('unscored jobs fall below the floor', () {
      final split = rankAndSplitJobs([
        _job(id: 'n', postedAt: now),
        _job(id: 'y', max: 5000, postedAt: now),
      ]);
      expect(split.above.map((j) => j.id), ['y']);
      expect(split.below.map((j) => j.id), ['n']);
    });

    test('empty input splits to empty lists', () {
      final split = rankAndSplitJobs(const []);
      expect(split.above, isEmpty);
      expect(split.below, isEmpty);
    });
  });
}
