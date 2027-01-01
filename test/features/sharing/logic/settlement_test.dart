import 'package:flutter_test/flutter_test.dart';
import 'package:wechiye/core/money/money.dart';
import 'package:wechiye/features/sharing/logic/settlement.dart';
import 'package:wechiye/features/transactions/data/money_transaction.dart';

MoneyTransaction _tx({
  required TransactionType type,
  required int birr,
  required DateTime date,
  Payer paidBy = Payer.me,
}) {
  return MoneyTransaction(
    type: type,
    description: 'test',
    amountCents: birr * 100,
    date: date,
    paidBy: paidBy,
  );
}

void main() {
  group('Settlement', () {
    test('the paper example: 3000 then 2000 means friend pays 1000', () {
      final all = [
        _tx(
          type: TransactionType.expense,
          birr: 3000,
          date: DateTime(2027, 1, 10),
          paidBy: Payer.me,
        ),
        _tx(
          type: TransactionType.expense,
          birr: 2000,
          date: DateTime(2027, 2, 10),
          paidBy: Payer.friend,
        ),
      ];

      final settlement = settlementForRange(
        all,
        DateTime(2027, 1),
        DateTime(2027, 2),
      );

      expect(settlement.mePaidCents, 300000);
      expect(settlement.friendPaidCents, 200000);
      expect(settlement.balanceCents, 100000);
      expect(formatCents(settlement.balanceCents), '1,000.00 birr');
      expect(settlement.isSettled, isFalse);
    });

    test('balance is negative when I paid less', () {
      final settlement = Settlement.from([
        _tx(
          type: TransactionType.expense,
          birr: 2000,
          date: DateTime(2027, 1, 10),
          paidBy: Payer.me,
        ),
        _tx(
          type: TransactionType.expense,
          birr: 3000,
          date: DateTime(2027, 2, 10),
          paidBy: Payer.friend,
        ),
      ]);

      expect(settlement.balanceCents, -100000);
    });

    test('equal spending is settled', () {
      final settlement = Settlement.from([
        _tx(
          type: TransactionType.expense,
          birr: 1500,
          date: DateTime(2027, 1, 10),
          paidBy: Payer.me,
        ),
        _tx(
          type: TransactionType.expense,
          birr: 1500,
          date: DateTime(2027, 2, 10),
          paidBy: Payer.friend,
        ),
      ]);

      expect(settlement.balanceCents, 0);
      expect(settlement.isSettled, isTrue);
    });

    test('income is personal and ignored', () {
      final settlement = Settlement.from([
        _tx(
          type: TransactionType.expense,
          birr: 1000,
          date: DateTime(2027, 1, 10),
          paidBy: Payer.me,
        ),
        _tx(
          type: TransactionType.income,
          birr: 5000,
          date: DateTime(2027, 1, 11),
          paidBy: Payer.friend,
        ),
      ]);

      expect(settlement.mePaidCents, 100000);
      expect(settlement.friendPaidCents, 0);
      expect(settlement.balanceCents, 100000);
    });

    test('adds cents correctly without floating point errors', () {
      final settlement = Settlement.from([
        _tx(
          type: TransactionType.expense,
          birr: 0,
          date: DateTime(2027, 1, 1),
          paidBy: Payer.me,
        ).copyWith(amountCents: 10),
        _tx(
          type: TransactionType.expense,
          birr: 0,
          date: DateTime(2027, 1, 2),
          paidBy: Payer.me,
        ).copyWith(amountCents: 20),
      ]);

      expect(settlement.mePaidCents, 30);
    });
  });

  group('settlementForRange', () {
    final all = [
      _tx(
        type: TransactionType.expense,
        birr: 500,
        date: DateTime(2026, 12, 15),
        paidBy: Payer.friend,
      ),
      _tx(
        type: TransactionType.expense,
        birr: 3000,
        date: DateTime(2027, 1, 10),
        paidBy: Payer.me,
      ),
      _tx(
        type: TransactionType.expense,
        birr: 2000,
        date: DateTime(2027, 2, 10),
        paidBy: Payer.friend,
      ),
      _tx(
        type: TransactionType.expense,
        birr: 400,
        date: DateTime(2027, 3, 1),
        paidBy: Payer.me,
      ),
    ];

    test('includes both end months and excludes others', () {
      final settlement = settlementForRange(
        all,
        DateTime(2027, 1),
        DateTime(2027, 2),
      );
      expect(settlement.mePaidCents, 300000);
      expect(settlement.friendPaidCents, 200000);
    });

    test('a single month range works', () {
      final settlement = settlementForRange(
        all,
        DateTime(2027, 2),
        DateTime(2027, 2),
      );
      expect(settlement.mePaidCents, 0);
      expect(settlement.friendPaidCents, 200000);
    });

    test('reversed range returns zero', () {
      final settlement = settlementForRange(
        all,
        DateTime(2027, 2),
        DateTime(2027, 1),
      );
      expect(settlement.balanceCents, 0);
      expect(settlement.totalCents, 0);
    });
  });

  group('monthlyBreakdown', () {
    final all = [
      _tx(
        type: TransactionType.expense,
        birr: 3000,
        date: DateTime(2027, 1, 10),
        paidBy: Payer.me,
      ),
      _tx(
        type: TransactionType.expense,
        birr: 500,
        date: DateTime(2027, 1, 20),
        paidBy: Payer.friend,
      ),
      _tx(
        type: TransactionType.expense,
        birr: 2000,
        date: DateTime(2027, 2, 10),
        paidBy: Payer.friend,
      ),
    ];

    test('returns one entry per month including empty months', () {
      final months = monthlyBreakdown(
        all,
        DateTime(2027, 1),
        DateTime(2027, 3),
      );

      expect(months.length, 3);
      expect(months[0].month, DateTime(2027, 1));
      expect(months[0].mePaidCents, 300000);
      expect(months[0].friendPaidCents, 50000);
      expect(months[0].totalCents, 350000);

      expect(months[1].month, DateTime(2027, 2));
      expect(months[1].mePaidCents, 0);
      expect(months[1].friendPaidCents, 200000);

      expect(months[2].month, DateTime(2027, 3));
      expect(months[2].totalCents, 0);
    });

    test('returns empty list for a reversed range', () {
      expect(
        monthlyBreakdown(all, DateTime(2027, 3), DateTime(2027, 1)),
        isEmpty,
      );
    });
  });
}
