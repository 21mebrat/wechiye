import '../data/money_transaction.dart';

class MoneySummary {
  final int incomeCents;
  final int expenseCents;

  const MoneySummary(this.incomeCents, this.expenseCents);

  int get balanceCents => incomeCents - expenseCents;

  factory MoneySummary.from(List<MoneyTransaction> items) {
    int total(TransactionType type) => items
        .where((t) => t.type == type)
        .fold(0, (sum, t) => sum + t.amountCents);

    return MoneySummary(
      total(TransactionType.income),
      total(TransactionType.expense),
    );
  }
}
