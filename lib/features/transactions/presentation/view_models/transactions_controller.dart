import 'package:flutter/foundation.dart';

import '../../../sharing/data/settings_repository.dart';
import '../../data/money_transaction.dart';
import '../../data/transaction_repository.dart';
import '../../logic/month.dart';
import '../../logic/summary.dart';

/// App state for transactions, the selected month and the sharing mode.
///
/// The whole app shares one instance. Widgets rebuild with
/// `ListenableBuilder(listenable: controller, ...)`.
class TransactionsController extends ChangeNotifier {
  TransactionsController({
    required this._transactions,
    required this._settings,
  });

  final TransactionRepository _transactions;
  final SettingsRepository _settings;

  List<MoneyTransaction> _all = const [];
  DateTime _month = startOfMonth(DateTime.now());
  AppMode _mode = AppMode.single;
  bool _loading = true;
  Object? _loadError;

  /// Every transaction, newest first.
  List<MoneyTransaction> get all => _all;

  /// The month shown on the home screen (always the first day of the month).
  DateTime get month => _month;

  AppMode get mode => _mode;
  bool get isShared => _mode == AppMode.shared;
  bool get loading => _loading;
  Object? get loadError => _loadError;

  /// Transactions in the selected month, newest first.
  List<MoneyTransaction> get visibleTransactions =>
      transactionsInMonth(_all, _month);

  /// Income / expense / balance for the selected month.
  MoneySummary get summary => MoneySummary.from(visibleTransactions);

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

  /// Saves a new transaction and shows the month it belongs to.
  Future<void> addTransaction(MoneyTransaction draft) async {
    final saved = await _transactions.insert(draft);
    _all = _sorted([..._all, saved]);
    if (!isSameMonth(saved.date, _month)) {
      _month = startOfMonth(saved.date);
    }
    notifyListeners();
  }

  /// Saves changes to an existing transaction.
  Future<void> updateTransaction(MoneyTransaction updated) async {
    await _transactions.update(updated);
    _all = _sorted([
      for (final t in _all)
        if (t.id == updated.id) updated else t,
    ]);
    notifyListeners();
  }

  /// Deletes the transaction with [id].
  Future<void> deleteTransaction(int id) async {
    await _transactions.delete(id);
    _all = _all.where((t) => t.id != id).toList();
    notifyListeners();
  }

  void previousMonth() => setMonth(addMonths(_month, -1));

  void nextMonth() => setMonth(addMonths(_month, 1));

  void setMonth(DateTime month) {
    final next = startOfMonth(month);
    if (isSameMonth(next, _month)) return;
    _month = next;
    notifyListeners();
  }

  void goToCurrentMonth() => setMonth(DateTime.now());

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
      final byDate = b.date.compareTo(a.date);
      if (byDate != 0) return byDate;
      return (b.id ?? 0).compareTo(a.id ?? 0);
    });
    return copy;
  }
}
