import 'package:intl/intl.dart';

/// Every date and time pattern the app shows.
abstract final class DateFormats {
  /// `24 Dec 2026`
  static final day = DateFormat('d MMM yyyy');

  /// `24 Dec`
  static final dayMonth = DateFormat('d MMM');

  /// `Thu, 24 Dec 2026`
  static final weekdayDay = DateFormat('EEE, d MMM yyyy');

  /// `Thursday`
  static final weekday = DateFormat('EEEE');

  /// `Dec`
  static final month = DateFormat('MMM');

  /// `December 2026`
  static final monthYear = DateFormat('MMMM yyyy');

  /// `1:20 PM`
  static final time = DateFormat('h:mm a');

  /// `24 Dec, 1:20 PM`
  static final dayMonthTime = DateFormat('d MMM, h:mm a');

  /// `24 Dec 2026, 1:20 PM`
  static final dayTime = DateFormat('d MMM yyyy, h:mm a');

  /// `24 Dec 2026, 1:20:45 PM`
  static final dayTimeSeconds = DateFormat('d MMM yyyy, h:mm:ss a');
}

/// API date (`2026-12-24`) for display: `24 Dec 2026`. Unparsable input is shown as it came.
String formatApiDay(String raw) {
  final day = DateTime.tryParse(raw);
  return day == null ? raw : DateFormats.day.format(day);
}

/// API time (`13:20:00`) for display: `1:20 PM`.
String formatApiTime(String raw) {
  final time = DateTime.tryParse('2000-01-01T$raw');
  return time == null ? raw : DateFormats.time.format(time);
}

/// `45 min`, `2 h`, `11 h 51 min`.
String formatMinutes(int minutes) {
  if (minutes < 60) return '$minutes min';
  final rest = minutes % 60;
  return rest == 0 ? '${minutes ~/ 60} h' : '${minutes ~/ 60} h $rest min';
}
