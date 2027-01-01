import '../../../core/ethiopian_calendar/ethiopian_date.dart';
import '../../transactions/data/money_transaction.dart';
import '../../transactions/logic/transaction_filters.dart';

/// Cash settlement between two people who share costs.
///
/// Rule: each person covers a full Ethiopian month in turn. Over the months
/// being settled, whoever paid more for expenses receives the difference in
/// cash from the other person.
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

/// One Ethiopian month of the settlement breakdown.
class MonthSettlement {
  final EthiopianMonth month;
  final int mePaidCents;
  final int friendPaidCents;

  const MonthSettlement({
    required this.month,
    required this.mePaidCents,
    required this.friendPaidCents,
  });

  int get totalCents => mePaidCents + friendPaidCents;
}

/// Total settlement from [fromMonth] to [toMonth], both included.
Settlement settlementForRange(
  List<MoneyTransaction> all,
  EthiopianMonth fromMonth,
  EthiopianMonth toMonth,
) {
  if (toMonth.isBefore(fromMonth)) {
    return const Settlement(mePaidCents: 0, friendPaidCents: 0);
  }
  return Settlement.from(
    transactionsInRange(all, fromMonth.start, toMonth.endExclusive),
  );
}

/// Expenses per Ethiopian month from [fromMonth] to [toMonth], both included.
List<MonthSettlement> monthlyBreakdown(
  List<MoneyTransaction> all,
  EthiopianMonth fromMonth,
  EthiopianMonth toMonth,
) {
  if (toMonth.isBefore(fromMonth)) return const [];

  final result = <MonthSettlement>[];
  var month = fromMonth;
  while (true) {
    final settlement = Settlement.from(
      transactionsInRange(all, month.start, month.endExclusive),
    );
    result.add(
      MonthSettlement(
        month: month,
        mePaidCents: settlement.mePaidCents,
        friendPaidCents: settlement.friendPaidCents,
      ),
    );
    if (month == toMonth) break;
    month = month.next;
  }
  return result;
}
