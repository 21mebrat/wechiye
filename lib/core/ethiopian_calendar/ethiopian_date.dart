/// Ethiopian calendar conversion, weeks and formatting.
///
/// 13 months: 12 months of 30 days, then Pagume with 5 days (6 in a leap
/// year). Leap years are years where `year % 4 == 3`. New Year (1 Meskerem)
/// falls on 11 September Gregorian, or 12 September when `year % 4 == 0`.
library;

class EthiopianDate {
  const EthiopianDate(this.year, this.month, this.day)
    : assert(month >= 1 && month <= 13),
      assert(day >= 1 && day <= 30);

  final int year;
  final int month; // 1 = Meskerem ... 13 = Pagume
  final int day;

  static const List<String> monthNames = [
    'Meskerem',
    'Tikimt',
    'Hidar',
    'Tahsas',
    'Tir',
    'Yekatit',
    'Megabit',
    'Miazia',
    'Ginbot',
    'Sene',
    'Hamle',
    'Nehase',
    'Pagume',
  ];

  static const List<String> weekdayNames = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static bool isLeapYear(int year) => year % 4 == 3;

  static int daysInMonthOf(int year, int month) =>
      month == 13 ? (isLeapYear(year) ? 6 : 5) : 30;

  /// 5 weeks for 30-day months, 1 week for Pagume.
  static int weekCountOf(int month) => month == 13 ? 1 : 5;

  /// Week 1 = days 1-7, week 2 = 8-14, week 3 = 15-21, week 4 = 22-28,
  /// week 5 = days 29-30.
  static int weekStartDay(int week) => (week - 1) * 7 + 1;

  static int weekEndDay(int year, int month, int week) {
    final end = weekStartDay(week) + 6;
    final last = daysInMonthOf(year, month);
    return end > last ? last : end;
  }

  int get daysInMonth => daysInMonthOf(year, month);
  int get weekCount => weekCountOf(month);

  /// Week of this day inside its month. Pagume is always week 1.
  int get weekOfMonth => month == 13 ? 1 : (day - 1) ~/ 7 + 1;

  String get monthName => monthNames[month - 1];

  int get weekday => toGregorian().weekday; // 1 = Monday ... 7 = Sunday
  String get weekdayName => weekdayNames[weekday - 1];

  // ---- Gregorian <-> Ethiopian conversion -------------------------------

  // Anchored on 1 Meskerem 2019 = 11 September 2026.
  static const int _anchorEthiopianYear = 2019;
  static const int _anchorGregorianYear = 2026;
  static const int _anchorMonth = 9;
  static const int _anchorDay = 11;

  // Days elapsed before `year` in the Ethiopian calendar, starting at year 1.
  static int _daysBeforeYear(int year) => 365 * (year - 1) + year ~/ 4;

  static int _utcDayNumber(DateTime date) {
    final utc = DateTime.utc(date.year, date.month, date.day);
    return utc.millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
  }

  static final int _anchorE = _daysBeforeYear(_anchorEthiopianYear);
  static final int _anchorG = _utcDayNumber(
    DateTime(_anchorGregorianYear, _anchorMonth, _anchorDay),
  );

  static int _dayNumber(int year, int month, int day) =>
      _daysBeforeYear(year) + (month - 1) * 30 + (day - 1);

  /// Ethiopian date of the Gregorian calendar day that contains [date].
  factory EthiopianDate.fromGregorian(DateTime date) {
    final e = _anchorE + (_utcDayNumber(date) - _anchorG);

    var low = 1;
    var high = e ~/ 365 + 2;
    while (low < high) {
      final mid = (low + high + 1) >> 1;
      if (_daysBeforeYear(mid) <= e) {
        low = mid;
      } else {
        high = mid - 1;
      }
    }

    final dayOfYear = e - _daysBeforeYear(low);
    final month = dayOfYear ~/ 30 + 1;
    final day = dayOfYear % 30 + 1;
    return EthiopianDate(low, month, day);
  }

  /// Local midnight of the Gregorian calendar day for this date.
  DateTime toGregorian() {
    final delta = _dayNumber(year, month, day) - _anchorE;
    final utc = DateTime.utc(
      _anchorGregorianYear,
      _anchorMonth,
      _anchorDay,
    ).add(Duration(days: delta));
    return DateTime(utc.year, utc.month, utc.day);
  }

  EthiopianDate addDays(int days) {
    final g = toGregorian();
    return EthiopianDate.fromGregorian(DateTime(g.year, g.month, g.day + days));
  }

  @override
  bool operator ==(Object other) =>
      other is EthiopianDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => '$day $monthName $year';
}

/// One Ethiopian month (used for monthly totals and settlement periods).
class EthiopianMonth {
  const EthiopianMonth(this.year, this.month)
    : assert(month >= 1 && month <= 13);

  final int year;
  final int month;

  factory EthiopianMonth.fromDate(DateTime date) {
    final ethiopian = EthiopianDate.fromGregorian(date);
    return EthiopianMonth(ethiopian.year, ethiopian.month);
  }

  int get daysInMonth => EthiopianDate.daysInMonthOf(year, month);
  bool get isLeapYear => EthiopianDate.isLeapYear(year);
  String get name => EthiopianDate.monthNames[month - 1];
  String get label => '$name $year';

  EthiopianMonth get next => month < 13
      ? EthiopianMonth(year, month + 1)
      : EthiopianMonth(year + 1, 1);

  EthiopianMonth get previous => month > 1
      ? EthiopianMonth(year, month - 1)
      : EthiopianMonth(year - 1, 13);

  /// Local midnight of day 1 of this month.
  DateTime get start => EthiopianDate(year, month, 1).toGregorian();

  /// Local midnight of day 1 of the next month (exclusive end).
  DateTime get endExclusive => next.start;

  bool isBefore(EthiopianMonth other) =>
      year < other.year || (year == other.year && month < other.month);

  bool isAfter(EthiopianMonth other) => other.isBefore(this);

  @override
  bool operator ==(Object other) =>
      other is EthiopianMonth && other.year == year && other.month == month;

  @override
  int get hashCode => Object.hash(year, month);

  @override
  String toString() => label;
}

/// "23 Tahsas 2019"
String formatEthiopianDate(EthiopianDate date) =>
    '${date.day} ${date.monthName} ${date.year}';

/// "Friday 23 Tahsas 2019"
String formatEthiopianDateWithWeekday(EthiopianDate date) =>
    '${date.weekdayName} ${date.day} ${date.monthName} ${date.year}';

/// "Friday 23" (weekday and day number, as shown in the day list).
String formatEthiopianDayLabel(EthiopianDate date) =>
    '${date.weekdayName} ${date.day}';

/// "Tahsas 2019"
String formatEthiopianMonth(EthiopianMonth month) => month.label;
