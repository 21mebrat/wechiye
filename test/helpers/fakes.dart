import 'package:wechiye/features/sharing/data/settings_repository.dart';
import 'package:wechiye/features/transactions/data/money_transaction.dart';
import 'package:wechiye/features/transactions/data/transaction_repository.dart';

/// In-memory repository for controller and widget tests.
class InMemoryTransactionRepository implements TransactionRepository {
  final List<MoneyTransaction> items = [];
  int _nextId = 1;
  bool failOnList = false;

  @override
  Future<List<MoneyTransaction>> listAll() async {
    if (failOnList) throw StateError('list failed');
    final copy = [...items];
    copy.sort((a, b) {
      final byDate = b.occurredAt.compareTo(a.occurredAt);
      if (byDate != 0) return byDate;
      return (b.id ?? 0).compareTo(a.id ?? 0);
    });
    return copy;
  }

  @override
  Future<MoneyTransaction> insert(MoneyTransaction transaction) async {
    final saved = transaction.copyWith(id: _nextId++);
    items.add(saved);
    return saved;
  }

  @override
  Future<void> update(MoneyTransaction transaction) async {
    final index = items.indexWhere((t) => t.id == transaction.id);
    if (index == -1) throw StateError('not found');
    items[index] = transaction;
  }

  @override
  Future<void> delete(int id) async {
    items.removeWhere((t) => t.id == id);
  }
}

class InMemorySettingsRepository implements SettingsRepository {
  AppMode mode = AppMode.single;
  bool failOnSet = false;

  @override
  Future<AppMode> getMode() async => mode;

  @override
  Future<void> setMode(AppMode mode) async {
    if (failOnSet) throw StateError('save failed');
    this.mode = mode;
  }
}
