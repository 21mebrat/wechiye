import 'package:flutter_test/flutter_test.dart';
import 'package:wechiye/core/ethiopian_calendar/ethiopian_date.dart';

void main() {
  group('required conversions', () {
    test('1 Meskerem 2019 = 11 September 2026', () {
      expect(EthiopianDate(2019, 1, 1).toGregorian(), DateTime(2026, 9, 11));
      expect(
        EthiopianDate.fromGregorian(DateTime(2026, 9, 11)),
        EthiopianDate(2019, 1, 1),
      );
    });

    test('23 Tahsas 2019 = 1 January 2027', () {
      expect(EthiopianDate(2019, 4, 23).toGregorian(), DateTime(2027, 1, 1));
      expect(
        EthiopianDate.fromGregorian(DateTime(2027, 1, 1)),
        EthiopianDate(2019, 4, 23),
      );
    });

    test('1 Meskerem 2020 = 12 September 2027', () {
      expect(EthiopianDate(2020, 1, 1).toGregorian(), DateTime(2027, 9, 12));
      expect(
        EthiopianDate.fromGregorian(DateTime(2027, 9, 12)),
        EthiopianDate(2020, 1, 1),
      );
    });
  });

  group('months and leap years', () {
    test('has the 13 month names in order', () {
      expect(EthiopianDate.monthNames, [
        'Meskerem',
        'Tikimt',
        'Hidar',
        'Tahsas',
        'Tir',
        'Yekatit',
        'Megabit',
        'Miazia',
        'Ginbot',
        'Sene',
        'Hamle',
        'Nehase',
        'Pagume',
      ]);
    });

    test('30 days for months 1-12', () {
      for (var month = 1; month <= 12; month++) {
        expect(EthiopianDate.daysInMonthOf(2019, month), 30);
      }
    });

    test('leap years are year % 4 == 3 and Pagume has 6 days', () {
      expect(EthiopianDate.isLeapYear(2019), isTrue);
      expect(EthiopianDate.isLeapYear(2020), isFalse);
      expect(EthiopianDate.isLeapYear(2023), isTrue);
      expect(EthiopianDate.isLeapYear(2024), isFalse);

      expect(EthiopianDate.daysInMonthOf(2019, 13), 6);
      expect(EthiopianDate.daysInMonthOf(2020, 13), 5);
    });

    test('full month and year day counts add up', () {
      // 2019 is a leap year: 12 * 30 + 6 = 366 days.
      expect(
        DateTime(2027, 9, 12).difference(DateTime(2026, 9, 11)).inDays,
        366,
      );
      // 2020 is not: 12 * 30 + 5 = 365 days.
      expect(
        DateTime(2028, 9, 11).difference(DateTime(2027, 9, 12)).inDays,
        365,
      );
    });

    test('round-trips every day from 2020 to 2035', () {
      var day = DateTime(2020, 1, 1);
      final end = DateTime(2035, 12, 31);
      while (!day.isAfter(end)) {
        final ethiopian = EthiopianDate.fromGregorian(day);
        expect(ethiopian.toGregorian(), day, reason: 'for $day');
        expect(ethiopian.day, inInclusiveRange(1, ethiopian.daysInMonth));
        day = DateTime(day.year, day.month, day.day + 1);
      }
    });
  });

  group('weeks', () {
    test('week of month follows the paper rule', () {
      EthiopianDate at(int day) => EthiopianDate(2019, 1, day);
      expect(at(1).weekOfMonth, 1);
      expect(at(7).weekOfMonth, 1);
      expect(at(8).weekOfMonth, 2);
      expect(at(14).weekOfMonth, 2);
      expect(at(15).weekOfMonth, 3);
      expect(at(21).weekOfMonth, 3);
      expect(at(22).weekOfMonth, 4);
      expect(at(28).weekOfMonth, 4);
      expect(at(29).weekOfMonth, 5);
      expect(at(30).weekOfMonth, 5);
    });

    test('Pagume has one week only', () {
      expect(EthiopianDate.weekCountOf(13), 1);
      expect(EthiopianDate.weekCountOf(1), 5);
      expect(EthiopianDate(2019, 13, 6).weekOfMonth, 1);
      expect(EthiopianDate(2020, 13, 5).weekOfMonth, 1);
    });

    test('week day ranges only include existing days', () {
      expect(EthiopianDate.weekStartDay(1), 1);
      expect(EthiopianDate.weekEndDay(2019, 1, 1), 7);
      expect(EthiopianDate.weekEndDay(2019, 1, 4), 28);
      expect(EthiopianDate.weekEndDay(2019, 1, 5), 30);

      expect(EthiopianDate.weekStartDay(1), 1);
      expect(EthiopianDate.weekEndDay(2019, 13, 1), 6); // leap Pagume
      expect(EthiopianDate.weekEndDay(2020, 13, 1), 5); // 5-day Pagume
    });

    test('addDays moves across day, month and year boundaries', () {
      expect(EthiopianDate(2019, 4, 23).addDays(1), EthiopianDate(2019, 4, 24));
      expect(EthiopianDate(2019, 1, 30).addDays(1), EthiopianDate(2019, 2, 1));
      expect(EthiopianDate(2019, 13, 6).addDays(1), EthiopianDate(2020, 1, 1));
      expect(EthiopianDate(2020, 1, 1).addDays(-1), EthiopianDate(2019, 13, 6));
    });
  });

  group('weekday names and formatting', () {
    test('23 Tahsas 2019 is a Friday', () {
      final date = EthiopianDate(2019, 4, 23);
      expect(date.weekdayName, 'Friday');
      expect(formatEthiopianDateWithWeekday(date), 'Friday 23 Tahsas 2019');
      expect(formatEthiopianDate(date), '23 Tahsas 2019');
    });

    test('Monday 9 example', () {
      final date = EthiopianDate(2019, 2, 9);
      expect(date.toGregorian(), DateTime(2026, 10, 19));
      expect(formatEthiopianDayLabel(date), 'Monday 9');
    });

    test('month labels', () {
      expect(EthiopianMonth(2019, 1).label, 'Meskerem 2019');
      expect(
        formatEthiopianMonth(const EthiopianMonth(2019, 13)),
        'Pagume 2019',
      );
    });
  });

  group('EthiopianMonth', () {
    test('next and previous cross year boundaries through Pagume', () {
      expect(
        const EthiopianMonth(2019, 13).next,
        const EthiopianMonth(2020, 1),
      );
      expect(
        const EthiopianMonth(2020, 1).previous,
        const EthiopianMonth(2019, 13),
      );
      expect(const EthiopianMonth(2019, 1).next, const EthiopianMonth(2019, 2));
      expect(
        const EthiopianMonth(2019, 1).previous,
        const EthiopianMonth(2018, 13),
      );
    });

    test('start and endExclusive cover the whole Ethiopian month', () {
      final meskerem = const EthiopianMonth(2019, 1);
      expect(meskerem.start, DateTime(2026, 9, 11));
      expect(meskerem.endExclusive, DateTime(2026, 10, 11));

      final pagume = const EthiopianMonth(2019, 13);
      // 12 * 30 days after 1 Meskerem 2019 (11 Sep 2026) = 6 Sep 2027.
      expect(pagume.start, DateTime(2027, 9, 6));
      expect(pagume.endExclusive, DateTime(2027, 9, 12));
      expect(pagume.daysInMonth, 6);
    });

    test('fromDate uses the Ethiopian month', () {
      expect(
        EthiopianMonth.fromDate(DateTime(2027, 1, 1)),
        const EthiopianMonth(2019, 4),
      );
    });
  });
}
