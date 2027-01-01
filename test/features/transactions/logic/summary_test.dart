import 'package:flutter_test/flutter_test.dart';
import 'package:wechiye/features/transactions/data/money_transaction.dart';
import 'package:wechiye/features/transactions/logic/summary.dart';

MoneyTransaction _tx(TransactionType type, int amountCents) {
  return MoneyTransaction(
    type: type,
    description: 'test',
    amountCents: amountCents,
    occurredAt: DateTime(2027, 1, 1),
  );
}

void main() {
  group('MoneySummary', () {
    test('adds income and expenses in cents', () {
      final summary = MoneySummary.from([
        _tx(TransactionType.income, 1500000),
        _tx(TransactionType.expense, 320000),
        _tx(TransactionType.expense, 85000),
      ]);

      expect(summary.incomeCents, 1500000);
      expect(summary.expenseCents, 405000);
      expect(summary.balanceCents, 1095000);
    });

    test('returns zeros for an empty list', () {
      final summary = MoneySummary.from([]);
      expect(summary.incomeCents, 0);
      expect(summary.expenseCents, 0);
      expect(summary.balanceCents, 0);
    });

    test('balance can be negative', () {
      final summary = MoneySummary.from([_tx(TransactionType.expense, 10050)]);
      expect(summary.balanceCents, -10050);
    });
  });
}
