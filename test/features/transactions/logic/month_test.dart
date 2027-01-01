import 'package:flutter_test/flutter_test.dart';
import 'package:wechiye/features/transactions/data/money_transaction.dart';
import 'package:wechiye/features/transactions/logic/month.dart';

MoneyTransaction _tx(DateTime date, {int amountCents = 100}) {
  return MoneyTransaction(
    type: TransactionType.expense,
    description: 'test',
    amountCents: amountCents,
    date: date,
  );
}

void main() {
  group('month math', () {
    test('startOfMonth drops day and time', () {
      expect(startOfMonth(DateTime(2027, 3, 17, 14, 30)), DateTime(2027, 3));
    });

    test('dateOnly drops time', () {
      expect(dateOnly(DateTime(2027, 3, 17, 14, 30)), DateTime(2027, 3, 17));
    });

    test('addMonths crosses year boundaries', () {
      expect(addMonths(DateTime(2027, 1), -1), DateTime(2026, 12));
      expect(addMonths(DateTime(2026, 12), 1), DateTime(2027, 1));
      expect(addMonths(DateTime(2027, 1, 15), 1), DateTime(2027, 2, 1));
    });

    test('isSameMonth compares year and month only', () {
      expect(isSameMonth(DateTime(2027, 1, 1), DateTime(2027, 1, 31)), isTrue);
      expect(isSameMonth(DateTime(2027, 1, 1), DateTime(2026, 1, 1)), isFalse);
      expect(isSameMonth(DateTime(2027, 1, 1), DateTime(2027, 2, 1)), isFalse);
    });

    test('formatMonth', () {
      expect(formatMonth(DateTime(2027, 1)), 'January 2027');
      expect(formatMonth(DateTime(2026, 12)), 'December 2026');
    });

    test('formatDate', () {
      expect(formatDate(DateTime(2027, 1, 5)), '5 Jan 2027');
      expect(formatDate(DateTime(2026, 12, 31)), '31 Dec 2026');
    });
  });

  group('transactionsInMonth', () {
    final all = [
      _tx(DateTime(2026, 12, 31, 23, 59), amountCents: 1),
      _tx(DateTime(2027, 1, 1), amountCents: 2),
      _tx(DateTime(2027, 1, 15, 12), amountCents: 3),
      _tx(DateTime(2027, 1, 31, 23, 59), amountCents: 4),
      _tx(DateTime(2027, 2, 1), amountCents: 5),
    ];

    test('includes the whole calendar month, excludes neighbours', () {
      final january = transactionsInMonth(all, DateTime(2027, 1, 20));
      expect(january.map((t) => t.amountCents), [2, 3, 4]);
    });

    test('works for an empty month', () {
      expect(transactionsInMonth(all, DateTime(2027, 6)), isEmpty);
    });

    test('transactionsInRange is start inclusive and end exclusive', () {
      final result = transactionsInRange(
        all,
        DateTime(2027, 1, 15),
        DateTime(2027, 2, 1),
      );
      expect(result.map((t) => t.amountCents), [3, 4]);
    });
  });
}
