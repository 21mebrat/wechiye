import '../../transactions/data/money_transaction.dart';
import '../../transactions/logic/month.dart';

/// Cash settlement between two people who share costs.
///
/// Rule: each person covers a full month in turn. Over the months being
/// settled, whoever paid more for expenses receives the difference in cash
/// from the other person.
///
/// Only expenses count. Income is personal and never part of the settlement.
class Settlement {
  final int mePaidCents;
  final int friendPaidCents;

  const Settlement({required this.mePaidCents, required this.friendPaidCents});

  /// Positive: friend owes me. Negative: I owe friend. Zero: settled.
  int get balanceCents => mePaidCents - friendPaidCents;

  int get totalCents => mePaidCents + friendPaidCents;

  bool get isSettled => balanceCents == 0;

  factory Settlement.from(Iterable<MoneyTransaction> transactions) {
    var me = 0;
    var friend = 0;
    for (final t in transactions) {
      if (t.type != TransactionType.expense) continue;
      if (t.paidBy == Payer.me) {
        me += t.amountCents;
      } else {
        friend += t.amountCents;
      }
    }
    return Settlement(mePaidCents: me, friendPaidCents: friend);
  }
}

/// One month of the settlement breakdown.
class MonthSettlement {
  final DateTime month;
  final int mePaidCents;
  final int friendPaidCents;

  const MonthSettlement({
    required this.month,
    required this.mePaidCents,
    required this.friendPaidCents,
  });

  int get totalCents => mePaidCents + friendPaidCents;
}

/// Expenses per month from [fromMonth] to [toMonth], both included.
List<MonthSettlement> monthlyBreakdown(
  List<MoneyTransaction> all,
  DateTime fromMonth,
  DateTime toMonth,
) {
  final start = startOfMonth(fromMonth);
  final last = startOfMonth(toMonth);
  if (last.isBefore(start)) return const [];

  final result = <MonthSettlement>[];
  for (var month = start; !month.isAfter(last); month = addMonths(month, 1)) {
    final settlement = Settlement.from(transactionsInMonth(all, month));
    result.add(
      MonthSettlement(
        month: month,
        mePaidCents: settlement.mePaidCents,
        friendPaidCents: settlement.friendPaidCents,
      ),
    );
  }
  return result;
}

/// Total settlement over [fromMonth]..[toMonth], both included.
Settlement settlementForRange(
  List<MoneyTransaction> all,
  DateTime fromMonth,
  DateTime toMonth,
) {
  final start = startOfMonth(fromMonth);
  final end = addMonths(startOfMonth(toMonth), 1);
  if (!end.isAfter(start)) {
    return const Settlement(mePaidCents: 0, friendPaidCents: 0);
  }
  return Settlement.from(transactionsInRange(all, start, end));
}
