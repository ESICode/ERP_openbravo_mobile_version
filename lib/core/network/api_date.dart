/// Parses `"2026-11-20 08:00:00"` and ISO-8601 timestamps.
DateTime? parseApiDate(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  if (trimmed.isEmpty) return null;
  return DateTime.tryParse(trimmed.replaceFirst(' ', 'T'));
}

/// Parses [value] and normalizes it to the device's local timezone.
///
/// The clock endpoints return ISO timestamps with a `Z` suffix, so displaying
/// them without this conversion would show UTC instead of WIB.
DateTime? parseApiLocalDate(Object? value) => parseApiDate(value)?.toLocal();

/// Formats a date the way the middleware write endpoints expect it.
///
/// The forms only pick a day, so the time is fixed at midnight.
String formatApiDateTime(DateTime value) {
  final date =
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
  return '$date 00:00:00';
}

/// Formats a date and its local time for endpoints that need both, such as
/// the manual-attendance clock-in/out fields.
String formatApiTimestamp(DateTime value) {
  final date =
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
  final hour = value.hour.toString().padLeft(2, '0');
  final minute = value.minute.toString().padLeft(2, '0');
  return '$date $hour:$minute:00';
}
