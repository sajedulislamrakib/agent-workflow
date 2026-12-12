import '../../features/sessions/domain/session_models.dart';

/// Classifies [target] relative to [now] into Today, Yesterday, Previous 7 Days, or Earlier.
DateBucket getDateBucket(DateTime target, [DateTime? now]) {
  final ref = (now ?? DateTime.now()).toLocal();
  final localTarget = target.toLocal();

  final startOfToday = DateTime(ref.year, ref.month, ref.day);
  final startOfTarget = DateTime(
    localTarget.year,
    localTarget.month,
    localTarget.day,
  );

  final diffDays = startOfToday.difference(startOfTarget).inDays;

  if (diffDays <= 0) return DateBucket.today;
  if (diffDays == 1) return DateBucket.yesterday;
  if (diffDays <= 7) return DateBucket.previous7Days;
  return DateBucket.earlier;
}

/// Filters sessions by [query], sorts pinned first then most recent, and groups by [DateBucket].
List<SessionGroup> groupAndFilterSessions(
  List<SessionItem> sessions,
  String query, {
  DateTime? now,
}) {
  final normalized = query.trim().toLowerCase();

  final filtered = normalized.isEmpty
      ? sessions
      : sessions
            .where((s) {
              return s.title.toLowerCase().contains(normalized) ||
                  s.stack.toLowerCase().contains(normalized);
            })
            .toList(growable: false);

  final sorted = [...filtered]
    ..sort((a, b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      return b.updatedAt.compareTo(a.updatedAt);
    });

  final map = <DateBucket, List<SessionItem>>{
    for (final bucket in DateBucket.values) bucket: <SessionItem>[],
  };

  for (final session in sorted) {
    final bucket = getDateBucket(session.updatedAt, now);
    map[bucket]!.add(session);
  }

  return [
    for (final bucket in DateBucket.values)
      if (map[bucket]!.isNotEmpty)
        SessionGroup(bucket: bucket, sessions: map[bucket]!),
  ];
}
