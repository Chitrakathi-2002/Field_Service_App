import 'package:intl/intl.dart';

final _day = DateFormat('d MMM yyyy');
final _clock = DateFormat('h:mm a');

/// API date (`2026-12-24`) for display: `24 Dec 2026`. Unparsable input is shown as it came.
String formatApiDay(String raw) {
  final day = DateTime.tryParse(raw);
  return day == null ? raw : _day.format(day);
}

/// API time (`13:20:00`) for display: `1:20 PM`.
String formatApiTime(String raw) {
  final time = DateTime.tryParse('2000-01-01T$raw');
  return time == null ? raw : _clock.format(time);
}

/// `45 min`, `2 h`, `11 h 51 min`.
String formatMinutes(int minutes) {
  if (minutes < 60) return '$minutes min';
  final rest = minutes % 60;
  return rest == 0 ? '${minutes ~/ 60} h' : '${minutes ~/ 60} h $rest min';
}
