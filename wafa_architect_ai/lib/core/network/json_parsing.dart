/// Shared, defensive JSON parsing helpers used by every `data/` repository.
///
/// Keeps DTO decoding in one place (DRY) so incoming backend payloads are read
/// with identical null/length/bool coercion rules and no repository reimplements
/// the same `_asMap` / `_asInt` helpers.
library;

/// Returns [value] as a `Map<String, dynamic>` or `null` when it is not a map.
Map<String, dynamic>? asJsonMap(Object? value) =>
    value is Map<String, dynamic> ? value : null;

/// Returns [value] as a `Map<String, dynamic>`, or an empty map when absent.
Map<String, dynamic> asJsonMapOrEmpty(Object? value) =>
    asJsonMap(value) ?? const <String, dynamic>{};

/// Coerces [value] to a [String], falling back to [fallback].
String asString(Object? value, {String fallback = ''}) {
  if (value == null) return fallback;
  if (value is String) return value;
  return value.toString();
}

/// Coerces [value] to an [int], tolerating numeric strings and doubles.
int asInt(Object? value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim()) ?? fallback;
  return fallback;
}

/// Coerces [value] to a `double?`, tolerating numeric strings.
double? asDoubleOrNull(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim());
  return null;
}

/// Coerces [value] to a `double`, falling back to [fallback].
double asDouble(Object? value, {double fallback = 0}) =>
    asDoubleOrNull(value) ?? fallback;

/// Reads a boolean, treating explicit `false` (and `0`/`"false"`) as false and
/// treating [defaultWhenMissing] otherwise.
bool asBool(Object? value, {bool defaultWhenMissing = false}) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final normalized = value.trim().toLowerCase();
    if (normalized == 'true') return true;
    if (normalized == 'false') return false;
  }
  return defaultWhenMissing;
}

/// Returns a `List<String>` from a JSON array, stringifying each element.
List<String> asStringList(Object? value) => value is List
    ? value.map((e) => e.toString()).toList(growable: false)
    : const [];

/// Returns a `Map<String, String>` from a JSON object of scalar values.
Map<String, String> asStringMap(Object? value) {
  final map = asJsonMap(value);
  if (map == null) return const {};
  return {
    for (final entry in map.entries)
      if (entry.value != null) entry.key: entry.value.toString(),
  };
}

/// Maps a JSON array with [parse], skipping any element that is not a map.
List<T> asObjectList<T>(Object? value, T Function(Map<String, dynamic>) parse) {
  if (value is! List) return const [];
  final result = <T>[];
  for (final entry in value) {
    final map = asJsonMap(entry);
    if (map != null) result.add(parse(map));
  }
  return result;
}
