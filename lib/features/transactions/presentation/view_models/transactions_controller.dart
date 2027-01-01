import 'package:flutter/foundation.dart';

import '../../../../core/ethiopian_calendar/ethiopian_date.dart';
import '../../../sharing/data/settings_repository.dart';
import '../../data/money_transaction.dart';
import '../../data/transaction_repository.dart';
import '../../logic/summary.dart';
import '../../logic/transaction_filters.dart';

/// App state: transactions, the selected Ethiopian date and the sharing mode.
///
/// The whole app shares one instance. Widgets rebuild with
/// `ListenableBuilder(listenable: controller, ...)`.
class TransactionsController extends ChangeNotifier {
  TransactionsController({
    required this._transactions,
    required this._settings,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    _selectedDate = EthiopianDate.fromGregorian(_clock());
  }

  final TransactionRepository _transactions;
  final SettingsRepository _settings;
  final DateTime Function() _clock;

  List<MoneyTransaction> _all = const [];
  late EthiopianDate _selectedDate;
  AppMode _mode = AppMode.single;
  bool _loading = true;
  Object? _loadError;

  /// Current Gregorian date and time from the controller clock.
  DateTime get now => _clock();

  /// Today in the Ethiopian calendar.
  EthiopianDate get today => EthiopianDate.fromGregorian(_clock());

  /// The day shown on the home screen.
  EthiopianDate get selectedDate => _selectedDate;

  bool get isToday => _selectedDate == today;

  EthiopianMonth get selectedMonth =>
      EthiopianMonth(_selectedDate.year, _selectedDate.month);

  /// Every transaction, newest first.
  List<MoneyTransaction> get all => _all;

  AppMode get mode => _mode;
  bool get isShared => _mode == AppMode.shared;
  bool get loading => _loading;
  Object? get loadError => _loadError;

  /// Transactions on the selected Ethiopian day, newest first.
  List<MoneyTransaction> get dayTransactions {
    final g = _selectedDate.toGregorian();
    return transactionsInRange(
      _all,
      DateTime(g.year, g.month, g.day),
      DateTime(g.year, g.month, g.day + 1),
    );
  }

  /// Transactions in the selected Ethiopian week (within its month).
  List<MoneyTransaction> get weekTransactions {
    final startDay = EthiopianDate.weekStartDay(_selectedDate.weekOfMonth);
    final endDay = EthiopianDate.weekEndDay(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.weekOfMonth,
    );
    final start = EthiopianDate(
      _selectedDate.year,
      _selectedDate.month,
      startDay,
    ).toGregorian();
    final end = EthiopianDate(
      _selectedDate.year,
      _selectedDate.month,
      endDay,
    ).toGregorian();
    return transactionsInRange(
      _all,
      start,
      DateTime(end.year, end.month, end.day + 1),
    );
  }

  /// Transactions in the selected Ethiopian month.
  List<MoneyTransaction> get monthTransactions {
    final month = selectedMonth;
    return transactionsInRange(_all, month.start, month.endExclusive);
  }

  /// Spending total for the selected day.
  int get dayExpenseCents => sumExpenseCents(dayTransactions);

  /// Spending total for the selected week.
  int get weekExpenseCents => sumExpenseCents(weekTransactions);

  /// Spending total for the selected month.
  int get monthExpenseCents => sumExpenseCents(monthTransactions);

  /// Income / expense / balance for the selected Ethiopian month.
  MoneySummary get summary => MoneySummary.from(monthTransactions);

  /// Loads transactions and settings from storage. Call once at startup.
  Future<void> load() async {
    _loading = true;
    _loadError = null;
    notifyListeners();
    try {
      final all = await _transactions.listAll();
      final mode = await _settings.getMode();
      _all = _sorted(all);
      _mode = mode;
    } catch (error) {
      _loadError = error;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Saves a new transaction and moves the view to its Ethiopian day.
  Future<void> addTransaction(MoneyTransaction draft) async {
    final saved = await _transactions.insert(draft);
    _all = _sorted([..._all, saved]);
    _selectedDate = EthiopianDate.fromGregorian(saved.occurredAt);
    notifyListeners();
  }

  /// Saves changes to an existing transaction.
  Future<void> updateTransaction(MoneyTransaction updated) async {
    await _transactions.update(updated);
    _all = _sorted([
      for (final t in _all)
        if (t.id == updated.id) updated else t,
    ]);
    _selectedDate = EthiopianDate.fromGregorian(updated.occurredAt);
    notifyListeners();
  }

  /// Deletes the transaction with [id].
  Future<void> deleteTransaction(int id) async {
    await _transactions.delete(id);
    _all = _all.where((t) => t.id != id).toList();
    notifyListeners();
  }

  /// Shows the given Ethiopian day.
  void selectDate(EthiopianDate date) {
    if (date == _selectedDate) return;
    _selectedDate = date;
    notifyListeners();
  }

  void previousDay() => selectDate(_selectedDate.addDays(-1));

  void nextDay() => selectDate(_selectedDate.addDays(1));

  void previousMonth() => _moveToMonth(selectedMonth.previous);

  void nextMonth() => _moveToMonth(selectedMonth.next);

  void _moveToMonth(EthiopianMonth month) {
    final day = _selectedDate.day > month.daysInMonth
        ? month.daysInMonth
        : _selectedDate.day;
    selectDate(EthiopianDate(month.year, month.month, day));
  }

  void goToToday() => selectDate(today);

  /// Switches between single and shared mode and saves the choice.
  Future<void> setMode(AppMode mode) async {
    if (mode == _mode) return;
    await _settings.setMode(mode);
    _mode = mode;
    notifyListeners();
  }

  List<MoneyTransaction> _sorted(List<MoneyTransaction> items) {
    final copy = [...items];
    copy.sort((a, b) {
      final byTime = b.occurredAt.compareTo(a.occurredAt);
      if (byTime != 0) return byTime;
      return (b.id ?? 0).compareTo(a.id ?? 0);
    });
    return copy;
  }
}
