import 'package:sqflite/sqflite.dart';

import '../../../core/money/money.dart';
import 'money_transaction.dart';

/// Storage contract. Screens and tests depend on this, not on sqflite.
abstract interface class TransactionRepository {
  /// All transactions, newest first (newest id first at the same time).
  Future<List<MoneyTransaction>> listAll();

  /// Saves a new transaction and returns it with the database id.
  Future<MoneyTransaction> insert(MoneyTransaction transaction);

  /// Updates an existing transaction. Requires [MoneyTransaction.id].
  Future<void> update(MoneyTransaction transaction);

  /// Deletes the transaction with [id].
  Future<void> delete(int id);
}

class SqfliteTransactionRepository implements TransactionRepository {
  SqfliteTransactionRepository(this._db);

  final Database _db;

  static const table = 'transactions';

  @override
  Future<List<MoneyTransaction>> listAll() async {
    final rows = await _db.query(table, orderBy: 'date DESC, id DESC');
    return rows.map(MoneyTransaction.fromMap).toList();
  }

  @override
  Future<MoneyTransaction> insert(MoneyTransaction transaction) async {
    _validate(transaction);
    final map = transaction.toMap()..remove('id');
    final id = await _db.insert(table, map);
    return transaction.copyWith(id: id);
  }

  @override
  Future<void> update(MoneyTransaction transaction) async {
    final id = transaction.id;
    if (id == null) {
      throw ArgumentError('Cannot update a transaction without an id');
    }
    _validate(transaction);
    final map = transaction.toMap()..remove('id');
    await _db.update(table, map, where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> delete(int id) async {
    await _db.delete(table, where: 'id = ?', whereArgs: [id]);
  }

  void _validate(MoneyTransaction transaction) {
    if (transaction.description.trim().isEmpty) {
      throw ArgumentError('Description is required');
    }
    if (transaction.isIncome) {
      if (transaction.amountCents <= 0) {
        throw ArgumentError('Income amount must be more than zero');
      }
      return;
    }

    final quantity = transaction.quantityMilli;
    final unitPrice = transaction.unitPriceCents;
    if (quantity == null || unitPrice == null) {
      throw ArgumentError('Expense needs a quantity and a price of one');
    }
    if (quantity <= 0 || unitPrice <= 0) {
      throw ArgumentError('Expense quantity and price must be more than zero');
    }
    final expected = expenseTotalCents(quantity, unitPrice);
    if (expected <= 0) {
      throw ArgumentError('Expense total must be at least 0.01 birr');
    }
    if (transaction.amountCents != expected) {
      throw ArgumentError('Expense total does not match quantity x price');
    }
  }
}
