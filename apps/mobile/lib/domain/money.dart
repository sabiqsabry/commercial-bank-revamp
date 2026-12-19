/// Money is always integer minor units (cents). No floating point is used for
/// parsing or formatting.
library;

/// `LKR 48,765.25`. Negative values use a true minus sign; [signed] adds `+`.
String formatMoney(int minor, {String currency = 'LKR', bool signed = false}) {
  final abs = minor.abs();
  final whole = _group((abs ~/ 100).toString());
  final cents = (abs % 100).toString().padLeft(2, '0');
  final sign = minor < 0 ? '−' : (signed && minor > 0 ? '+' : '');
  return '$sign$currency $whole.$cents';
}

String _group(String digits) {
  final b = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) b.write(',');
    b.write(digits[i]);
  }
  return b.toString();
}

/// Parses "1,250.5" into 125050. Returns null for anything that is not a
/// non-negative amount with at most two decimals.
int? parseMoney(String input) {
  final s = input.replaceAll(',', '').trim();
  final m = RegExp(r'^(\d{0,11})(?:\.(\d{0,2}))?$').firstMatch(s);
  if (m == null) return null;
  final whole = m.group(1)!;
  final frac = m.group(2) ?? '';
  if (whole.isEmpty && frac.isEmpty) return null;
  return int.parse(whole.isEmpty ? '0' : whole) * 100 +
      int.parse(frac.padRight(2, '0'));
}

/// Keeps grouping while the user types: "12500.5" -> "12,500.5".
String groupTyped(String raw) {
  if (raw.isEmpty) return '';
  final parts = raw.split('.');
  final whole = _group(parts[0].isEmpty ? '0' : parts[0]);
  return parts.length > 1 ? '$whole.${parts[1]}' : whole;
}

/// Last four digits only: `•••• 1234`.
String maskNumber(String number) => number.length <= 4
    ? number
    : '•••• ${number.substring(number.length - 4)}';

/// Groups a full account or card number in fours.
String spacedNumber(String number) {
  final b = StringBuffer();
  for (var i = 0; i < number.length; i++) {
    if (i > 0 && i % 4 == 0) b.write(' ');
    b.write(number[i]);
  }
  return b.toString();
}
