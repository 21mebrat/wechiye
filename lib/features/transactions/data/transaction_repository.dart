import 'package:sqflite/sqflite.dart';

import 'money_transaction.dart';

/// Storage contract. Screens and tests depend on this, not on sqflite.
abstract interface class TransactionRepository {
  /// All transactions, newest date first (newest id first on the same date).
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
    final map = transaction.toMap()..remove('id');
    await _db.update(table, map, where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> delete(int id) async {
    await _db.delete(table, where: 'id = ?', whereArgs: [id]);
  }
}
