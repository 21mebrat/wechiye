import 'package:flutter_test/flutter_test.dart';
import 'package:wechiye/core/ethiopian_calendar/ethiopian_date.dart';
import 'package:wechiye/core/money/money.dart';
import 'package:wechiye/features/sharing/logic/settlement.dart';
import 'package:wechiye/features/transactions/data/money_transaction.dart';

MoneyTransaction _expense({
  required int birr,
  required DateTime at,
  Payer paidBy = Payer.me,
}) {
  return MoneyTransaction.expense(
    itemName: 'item',
    quantityMilli: 1000,
    unitPriceCents: birr * 100,
    occurredAt: at,
    paidBy: paidBy,
  );
}

MoneyTransaction _income({
  required int birr,
  required DateTime at,
  Payer paidBy = Payer.friend,
}) {
  return MoneyTransaction(
    type: TransactionType.income,
    description: 'income',
    amountCents: birr * 100,
    occurredAt: at,
    paidBy: paidBy,
  );
}

DateTime _ethDay(int year, int month, int day, {int hour = 12}) {
  final g = EthiopianDate(year, month, day).toGregorian();
  return DateTime(g.year, g.month, g.day, hour);
}

void main() {
  group('Settlement.from', () {
    test('the paper example: 3000 then 2000 means friend pays 1000', () {
      final settlement = Settlement.from([
        _expense(birr: 3000, at: _ethDay(2019, 1, 10)),
        _expense(birr: 2000, at: _ethDay(2019, 2, 10), paidBy: Payer.friend),
      ]);

      expect(settlement.mePaidCents, 300000);
      expect(settlement.friendPaidCents, 200000);
      expect(settlement.balanceCents, 100000);
      expect(formatCents(settlement.balanceCents), '1,000.00 birr');
      expect(settlement.isSettled, isFalse);
    });

    test('balance is negative when I paid less', () {
      final settlement = Settlement.from([
        _expense(birr: 2000, at: _ethDay(2019, 1, 10)),
        _expense(birr: 3000, at: _ethDay(2019, 2, 10), paidBy: Payer.friend),
      ]);
      expect(settlement.balanceCents, -100000);
    });

    test('equal spending is settled', () {
      final settlement = Settlement.from([
        _expense(birr: 1500, at: _ethDay(2019, 1, 10)),
        _expense(birr: 1500, at: _ethDay(2019, 2, 10), paidBy: Payer.friend),
      ]);
      expect(settlement.balanceCents, 0);
      expect(settlement.isSettled, isTrue);
    });

    test('income is personal and ignored', () {
      final settlement = Settlement.from([
        _expense(birr: 1000, at: _ethDay(2019, 1, 10)),
        _income(birr: 5000, at: _ethDay(2019, 1, 11)),
      ]);
      expect(settlement.friendPaidCents, 0);
      expect(settlement.balanceCents, 100000);
    });

    test('adds cents correctly without floating point errors', () {
      final settlement = Settlement.from([
        _expense(birr: 0, at: _ethDay(2019, 1, 1)).copyWith(amountCents: 10),
        _expense(birr: 0, at: _ethDay(2019, 1, 2)).copyWith(amountCents: 20),
      ]);
      expect(settlement.mePaidCents, 30);
    });
  });

  group('settlementForRange uses Ethiopian months', () {
    final all = [
      _expense(birr: 500, at: _ethDay(2018, 13, 5), paidBy: Payer.friend),
      _expense(birr: 3000, at: _ethDay(2019, 1, 1)),
      _expense(birr: 2000, at: _ethDay(2019, 2, 10), paidBy: Payer.friend),
      _expense(birr: 400, at: _ethDay(2019, 3, 1)),
      _expense(birr: 700, at: _ethDay(2019, 13, 6)),
      _expense(birr: 900, at: _ethDay(2020, 1, 1)),
    ];

    test('Meskerem + Tikimt 2019: friend pays 1000', () {
      final settlement = settlementForRange(
        all,
        const EthiopianMonth(2019, 1),
        const EthiopianMonth(2019, 2),
      );
      expect(settlement.mePaidCents, 300000);
      expect(settlement.friendPaidCents, 200000);
      expect(settlement.balanceCents, 100000);
    });

    test('includes both end months and excludes neighbours', () {
      final settlement = settlementForRange(
        all,
        const EthiopianMonth(2019, 1),
        const EthiopianMonth(2019, 1),
      );
      expect(settlement.mePaidCents, 300000);
      expect(settlement.friendPaidCents, 0);
    });

    test(
      'boundaries: 1 Meskerem belongs to Meskerem, 30 Nehase ends Nehase',
      () {
        final meskerem = settlementForRange(
          all,
          const EthiopianMonth(2019, 1),
          const EthiopianMonth(2019, 1),
        );
        // Only the 3000 birr expense on 1 Meskerem (not Pagume of 2018).
        expect(meskerem.mePaidCents, 300000);

        final lastDay = [
          _expense(birr: 100, at: _ethDay(2019, 12, 30, hour: 23)),
          _expense(birr: 200, at: _ethDay(2019, 13, 1, hour: 0)),
        ];
        final nehase = settlementForRange(
          lastDay,
          const EthiopianMonth(2019, 12),
          const EthiopianMonth(2019, 12),
        );
        expect(nehase.mePaidCents, 10000);
      },
    );

    test('Pagume 2019 has 6 days and ends before 1 Meskerem 2020', () {
      final pagume = settlementForRange(
        all,
        const EthiopianMonth(2019, 13),
        const EthiopianMonth(2019, 13),
      );
      expect(pagume.mePaidCents, 70000);

      final withNewYear = [
        _expense(birr: 1, at: _ethDay(2019, 13, 6, hour: 23)),
        _expense(birr: 2, at: _ethDay(2020, 1, 1, hour: 0)),
      ];
      final onlyPagume = settlementForRange(
        withNewYear,
        const EthiopianMonth(2019, 13),
        const EthiopianMonth(2019, 13),
      );
      expect(onlyPagume.mePaidCents, 100);
    });

    test('range can cross a year boundary', () {
      final settlement = settlementForRange(
        all,
        const EthiopianMonth(2019, 13),
        const EthiopianMonth(2020, 1),
      );
      expect(settlement.mePaidCents, 70000 + 90000);
    });

    test('reversed range returns zero', () {
      final settlement = settlementForRange(
        all,
        const EthiopianMonth(2019, 2),
        const EthiopianMonth(2019, 1),
      );
      expect(settlement.balanceCents, 0);
      expect(settlement.totalCents, 0);
    });
  });

  group('monthlyBreakdown', () {
    final all = [
      _expense(birr: 3000, at: _ethDay(2019, 1, 10)),
      _expense(birr: 500, at: _ethDay(2019, 1, 20), paidBy: Payer.friend),
      _expense(birr: 2000, at: _ethDay(2019, 2, 10), paidBy: Payer.friend),
    ];

    test('returns one entry per Ethiopian month including empty Pagume', () {
      final months = monthlyBreakdown(
        all,
        const EthiopianMonth(2019, 1),
        const EthiopianMonth(2019, 13),
      );

      expect(months.length, 13);
      expect(months.first.month, const EthiopianMonth(2019, 1));
      expect(months.first.mePaidCents, 300000);
      expect(months.first.friendPaidCents, 50000);
      expect(months.first.totalCents, 350000);

      expect(months[1].month, const EthiopianMonth(2019, 2));
      expect(months[1].mePaidCents, 0);
      expect(months[1].friendPaidCents, 200000);

      expect(months[5].totalCents, 0);
      expect(months.last.month, const EthiopianMonth(2019, 13));
      expect(months.last.month.daysInMonth, 6);
    });

    test('continues into the next Ethiopian year', () {
      final months = monthlyBreakdown(
        all,
        const EthiopianMonth(2019, 13),
        const EthiopianMonth(2020, 1),
      );
      expect(months.map((m) => m.month), [
        const EthiopianMonth(2019, 13),
        const EthiopianMonth(2020, 1),
      ]);
    });

    test('returns empty list for a reversed range', () {
      expect(
        monthlyBreakdown(
          all,
          const EthiopianMonth(2019, 3),
          const EthiopianMonth(2019, 1),
        ),
        isEmpty,
      );
    });
  });
}
