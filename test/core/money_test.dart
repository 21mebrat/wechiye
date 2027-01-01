import 'package:flutter_test/flutter_test.dart';
import 'package:wechiye/core/money/money.dart';

void main() {
  group('formatCents', () {
    test('formats zero', () {
      expect(formatCents(0), '0.00 birr');
    });

    test('formats cents with two decimals', () {
      expect(formatCents(5), '0.05 birr');
      expect(formatCents(150050), '1,500.50 birr');
      expect(formatCents(1500000), '15,000.00 birr');
    });

    test('formats large amounts with thousands separators', () {
      expect(formatCents(123456789), '1,234,567.89 birr');
    });

    test('formats negative amounts', () {
      expect(formatCents(-5), '-0.05 birr');
      expect(formatCents(-123456), '-1,234.56 birr');
    });

    test('can hide the currency symbol', () {
      expect(formatCents(150050, symbol: ''), '1,500.50');
    });
  });

  group('parseBirrToCents', () {
    test('parses whole birr', () {
      expect(parseBirrToCents('1500'), 150000);
      expect(parseBirrToCents('3000'), 300000);
      expect(parseBirrToCents(' 3000 '), 300000);
    });

    test('parses one or two decimal places', () {
      expect(parseBirrToCents('1500.5'), 150050);
      expect(parseBirrToCents('1500.50'), 150050);
      expect(parseBirrToCents('0.05'), 5);
    });

    test('accepts comma separators and spaces', () {
      expect(parseBirrToCents('1,500.50'), 150050);
      expect(parseBirrToCents('1 500.50'), 150050);
    });

    test('parses zero as zero cents', () {
      expect(parseBirrToCents('0'), 0);
    });

    test('rejects invalid input', () {
      expect(parseBirrToCents(''), isNull);
      expect(parseBirrToCents('abc'), isNull);
      expect(parseBirrToCents('12.345'), isNull);
      expect(parseBirrToCents('12.'), isNull);
      expect(parseBirrToCents('-5'), isNull);
      expect(parseBirrToCents('1.2.3'), isNull);
      expect(parseBirrToCents('.5'), isNull);
    });

    test('avoids floating point rounding', () {
      // 0.1 + 0.2 in cents must be exact.
      expect(parseBirrToCents('0.10')! + parseBirrToCents('0.20')!, 30);
      expect(parseBirrToCents('19.99'), 1999);
    });
  });

  group('centsToInput', () {
    test('formats cents without separators', () {
      expect(centsToInput(150050), '1500.50');
      expect(centsToInput(5), '0.05');
      expect(centsToInput(300000), '3000.00');
    });
  });
}
