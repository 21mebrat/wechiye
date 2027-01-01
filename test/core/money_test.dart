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

  group('parseQuantityToMilli', () {
    test('parses whole and decimal quantities', () {
      expect(parseQuantityToMilli('1'), 1000);
      expect(parseQuantityToMilli('1.5'), 1500);
      expect(parseQuantityToMilli('0.25'), 250);
      expect(parseQuantityToMilli('1.005'), 1005);
      expect(parseQuantityToMilli(' 2.50 '), 2500);
      expect(parseQuantityToMilli('0'), 0);
    });

    test('rejects invalid quantities', () {
      expect(parseQuantityToMilli(''), isNull);
      expect(parseQuantityToMilli('abc'), isNull);
      expect(parseQuantityToMilli('-1'), isNull);
      expect(parseQuantityToMilli('1.2345'), isNull);
      expect(parseQuantityToMilli('1.'), isNull);
      expect(parseQuantityToMilli('1,5'), isNull);
      expect(parseQuantityToMilli('1000000000'), isNull); // too large
    });
  });

  group('formatQuantityMilli', () {
    test('drops trailing zeros', () {
      expect(formatQuantityMilli(1000), '1');
      expect(formatQuantityMilli(1500), '1.5');
      expect(formatQuantityMilli(250), '0.25');
      expect(formatQuantityMilli(1005), '1.005');
      expect(formatQuantityMilli(0), '0');
    });
  });

  group('parseUnitPriceToCents', () {
    test('parses prices like money', () {
      expect(parseUnitPriceToCents('20'), 2000);
      expect(parseUnitPriceToCents('20.50'), 2050);
      expect(parseUnitPriceToCents('0'), 0);
    });

    test('rejects invalid or too large prices', () {
      expect(parseUnitPriceToCents('abc'), isNull);
      expect(parseUnitPriceToCents('12.345'), isNull);
      expect(parseUnitPriceToCents('10000000'), isNull);
    });
  });

  group('expenseTotalCents', () {
    test('multiplies quantity by price of one', () {
      // 1.5 kg x 200.00 birr = 300.00 birr
      expect(expenseTotalCents(1500, 20000), 30000);
      // 3 x 12.50 birr = 37.50 birr
      expect(expenseTotalCents(3000, 1250), 3750);
      // 0.25 x 40.00 birr = 10.00 birr
      expect(expenseTotalCents(250, 4000), 1000);
    });

    test('rounds half-up to the nearest cent', () {
      // 0.333 kg x 3.00 birr = 0.999 birr -> 1.00 birr
      expect(expenseTotalCents(333, 300), 100);
      // 1.5 x 0.01 birr = 0.015 birr -> 0.02 birr
      expect(expenseTotalCents(1500, 1), 2);
      // 1.5 x 0.03 birr = 0.045 birr -> 0.05 birr
      expect(expenseTotalCents(1500, 3), 5);
    });

    test('returns zero for non-positive inputs', () {
      expect(expenseTotalCents(0, 20000), 0);
      expect(expenseTotalCents(1500, 0), 0);
      expect(expenseTotalCents(-1000, 20000), 0);
    });
  });
}
