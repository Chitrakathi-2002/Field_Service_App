/// Tolerant readers for API JSON (numbers may arrive as strings, e.g. Decimal amounts).
library;

Map<String, dynamic> asMap(Object? value) =>
    value is Map<String, dynamic> ? value : <String, dynamic>{};

List<Map<String, dynamic>> asMapList(Object? value) =>
    value is List ? value.whereType<Map<String, dynamic>>().toList() : const [];

double? asDoubleOrNull(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '');
}

double asDouble(Object? value, [double fallback = 0]) => asDoubleOrNull(value) ?? fallback;

int asInt(Object? value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.round();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

String? asStringOrNull(Object? value) => value?.toString();

/// Local [DateTime] from an ISO-8601 string; null when absent or unparsable.
DateTime? asDateTime(Object? value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString())?.toLocal();
}

/// `yyyy-MM-dd` for query parameters and date fields.
String isoDate(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

/// `HH:mm:00` for time fields: the API stores whole minutes.
String isoMinute(DateTime time) =>
    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}:00';
