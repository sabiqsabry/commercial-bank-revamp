import 'package:combank_refresh/domain/dates.dart';
import 'package:combank_refresh/domain/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatMoney', () {
    test('formats cents with grouping and currency', () {
      expect(formatMoney(4876525), 'LKR 48,765.25');
      expect(formatMoney(0), 'LKR 0.00');
      expect(formatMoney(5), 'LKR 0.05');
      expect(formatMoney(100000), 'LKR 1,000.00');
      expect(formatMoney(100000000000), 'LKR 1,000,000,000.00');
      expect(formatMoney(184050, currency: 'USD'), 'USD 1,840.50');
    });

    test('shows the sign', () {
      expect(formatMoney(-849600), '−LKR 8,496.00');
      expect(formatMoney(38500000, signed: true), '+LKR 385,000.00');
      expect(formatMoney(0, signed: true), 'LKR 0.00');
    });
  });

  group('parseMoney', () {
    test('reads typed and pasted amounts without floating point', () {
      expect(parseMoney('5000'), 500000);
      expect(parseMoney('1,250.5'), 125050);
      expect(parseMoney('0.29'), 29);
      expect(parseMoney('.5'), 50);
      expect(parseMoney('12.'), 1200);
    });

    test('rejects anything else', () {
      for (final bad in ['', '.', 'abc', '-5', '1.234', '1e5']) {
        expect(parseMoney(bad), isNull, reason: bad);
      }
    });
  });

  test('masking, grouping and dates', () {
    expect(maskNumber('8000001234'), '•••• 1234');
    expect(groupTyped('12500.5'), '12,500.5');
    expect(formatDate(DateTime.utc(2026, 12, 5, 20)), '6 Dec 2026'); // Colombo time
    expect(addMonths(DateTime.utc(2027, 1, 31), 1), DateTime.utc(2027, 2, 28));
  });
}
