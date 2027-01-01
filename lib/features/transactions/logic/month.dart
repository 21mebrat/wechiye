import '../data/money_transaction.dart';

/// Drops the time part, keeping the local calendar day.
DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

/// First day of the month that contains [date].
DateTime startOfMonth(DateTime date) => DateTime(date.year, date.month);

/// Moves [month] by [delta] months. Handles year boundaries and negative values.
DateTime addMonths(DateTime month, int delta) =>
    DateTime(month.year, month.month + delta);

bool isSameMonth(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month;

const _monthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const _shortMonthNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Example: "January 2027".
String formatMonth(DateTime month) =>
    '${_monthNames[month.month - 1]} ${month.year}';

/// Example: "1 Jan 2027".
String formatDate(DateTime date) =>
    '${date.day} ${_shortMonthNames[date.month - 1]} ${date.year}';

/// Transactions with `startInclusive <= date < endExclusive`.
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
            !t.date.isBefore(startInclusive) && t.date.isBefore(endExclusive),
      )
      .toList();
}

/// Transactions inside the calendar month that contains [month].
List<MoneyTransaction> transactionsInMonth(
  List<MoneyTransaction> all,
  DateTime month,
) {
  final start = startOfMonth(month);
  return transactionsInRange(all, start, addMonths(start, 1));
}
