import 'package:flutter_test/flutter_test.dart';
import 'package:wechiye/features/transactions/data/money_transaction.dart';
import 'package:wechiye/features/transactions/logic/transaction_filters.dart';

MoneyTransaction _expense({
  required DateTime at,
  int quantityMilli = 1000,
  int unitPriceCents = 100,
}) {
  return MoneyTransaction.expense(
    itemName: 'item',
    quantityMilli: quantityMilli,
    unitPriceCents: unitPriceCents,
    occurredAt: at,
  );
}

MoneyTransaction _income({required DateTime at, int amountCents = 100}) {
  return MoneyTransaction(
    type: TransactionType.income,
    description: 'income',
    amountCents: amountCents,
    occurredAt: at,
  );
}

void main() {
  group('transactionsInRange', () {
    final all = [
      _expense(at: DateTime(2027, 1, 1, 0, 0)),
      _expense(at: DateTime(2027, 1, 1, 12, 30)),
      _expense(at: DateTime(2027, 1, 1, 23, 59)),
      _expense(at: DateTime(2027, 1, 2, 0, 0)),
    ];

    test('start is inclusive and end is exclusive', () {
      final day = transactionsInRange(
        all,
        DateTime(2027, 1, 1),
        DateTime(2027, 1, 2),
      );
      expect(day.length, 3);
    });

    test('compares by date and time, not only date', () {
      final afternoon = transactionsInRange(
        all,
        DateTime(2027, 1, 1, 12),
        DateTime(2027, 1, 1, 13),
      );
      expect(afternoon.single.occurredAt, DateTime(2027, 1, 1, 12, 30));
    });

    test('empty range returns nothing', () {
      expect(
        transactionsInRange(all, DateTime(2027, 5, 1), DateTime(2027, 5, 2)),
        isEmpty,
      );
    });
  });

  group('sumExpenseCents', () {
    test('adds only expenses', () {
      final items = [
        _expense(
          at: DateTime(2027, 1, 1),
          quantityMilli: 1500,
          unitPriceCents: 20000,
        ),
        _income(at: DateTime(2027, 1, 1), amountCents: 500000),
        _expense(
          at: DateTime(2027, 1, 1),
          quantityMilli: 2000,
          unitPriceCents: 1250,
        ),
      ];
      expect(sumExpenseCents(items), 30000 + 2500);
    });

    test('empty list is zero', () {
      expect(sumExpenseCents([]), 0);
    });
  });
}
