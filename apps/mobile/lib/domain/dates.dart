/// One date format everywhere: `6 Dec 2026`. Times are shown in Sri Lanka time
/// (UTC+05:30) regardless of the device zone, matching the bank's records.
library;

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
const _monthsLong = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

DateTime toColombo(DateTime d) =>
    d.toUtc().add(const Duration(hours: 5, minutes: 30));

String formatDate(DateTime d) {
  final l = toColombo(d);
  return '${l.day} ${_months[l.month - 1]} ${l.year}';
}

String formatShortDate(DateTime d) {
  final l = toColombo(d);
  return '${l.day} ${_months[l.month - 1]}';
}

String formatTime(DateTime d) {
  final l = toColombo(d);
  final h = l.hour % 12 == 0 ? 12 : l.hour % 12;
  return '$h:${l.minute.toString().padLeft(2, '0')} ${l.hour < 12 ? 'am' : 'pm'}';
}

String formatDateTime(DateTime d) => '${formatDate(d)}, ${formatTime(d)}';

String monthName(int month) => _monthsLong[month - 1];
String monthShort(int month) => _months[month - 1];

String relativeDay(DateTime d, DateTime now) {
  final a = toColombo(d), b = toColombo(now);
  final days = DateTime.utc(b.year, b.month, b.day)
      .difference(DateTime.utc(a.year, a.month, a.day))
      .inDays;
  if (days == 0) return 'Today';
  if (days == 1) return 'Yesterday';
  if (days == -1) return 'Tomorrow';
  return formatDate(d);
}

int daysUntil(DateTime d, DateTime now) {
  final a = toColombo(d), b = toColombo(now);
  return DateTime.utc(a.year, a.month, a.day)
      .difference(DateTime.utc(b.year, b.month, b.day))
      .inDays;
}

DateTime addMonths(DateTime d, int months) {
  final total = d.month - 1 + months;
  final y = d.year + (total / 12).floor();
  final m = total % 12 + 1;
  final last = DateTime.utc(y, m + 1, 0).day;
  return DateTime.utc(y, m, d.day > last ? last : d.day, d.hour, d.minute);
}
