import '../data/money_transaction.dart';

/// Transactions with `startInclusive <= occurredAt < endExclusive`.
///
/// Keeps the order of [all].
List<MoneyTransaction> transactionsInRange(
  List<MoneyTransaction> all,
  DateTime startInclusive,
  DateTime endExclusive,
) {
  return all
      .where(
        (t) =>
            !t.occurredAt.isBefore(startInclusive) &&
            t.occurredAt.isBefore(endExclusive),
      )
      .toList();
}

/// Sum of expense totals (income is ignored).
int sumExpenseCents(Iterable<MoneyTransaction> items) {
  var total = 0;
  for (final item in items) {
    if (item.isExpense) total += item.amountCents;
  }
  return total;
}
