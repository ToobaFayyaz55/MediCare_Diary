import 'package:intl/intl.dart';

/// Dates are stored as `yyyy-MM-dd` text, so they sort and compare correctly.
String dateKey(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

/// Moves by calendar days. Adding a 24-hour Duration would drift by an hour
/// when the clocks change.
DateTime addDays(DateTime date, int days) =>
    DateTime(date.year, date.month, date.day + days);

/// Formats minutes since midnight, for example 510 as "08:30 AM".
String formatMinutes(int minutes) =>
    DateFormat('hh:mm a').format(DateTime(2000, 1, 1, 0, minutes));

String dayPeriod(int minutes) {
  final hour = minutes ~/ 60;
  if (hour >= 5 && hour < 12) return 'Morning';
  if (hour >= 12 && hour < 17) return 'Afternoon';
  if (hour >= 17 && hour < 21) return 'Evening';
  return 'Night';
}
