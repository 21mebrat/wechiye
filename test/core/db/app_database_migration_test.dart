import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:wechiye/core/db/app_database.dart';
import 'package:wechiye/features/transactions/data/money_transaction.dart';
import 'package:wechiye/features/transactions/data/transaction_repository.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late String dbPath;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('wechiye_migration_');
    dbPath = p.join(tempDir.path, 'wechiye.db');
  });

  tearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  Future<void> createVersion1Database() async {
    final db = await databaseFactoryFfi.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
CREATE TABLE transactions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  type TEXT NOT NULL CHECK (type IN ('income', 'expense')),
  description TEXT NOT NULL,
  amount_cents INTEGER NOT NULL CHECK (amount_cents > 0),
  date TEXT NOT NULL,
  paid_by TEXT NOT NULL DEFAULT 'me' CHECK (paid_by IN ('me', 'friend'))
)''');
          await db.execute(
            'CREATE INDEX idx_transactions_date ON transactions(date)',
          );
          await db.execute(
            'CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
          );
        },
      ),
    );
    await db.insert('transactions', {
      'type': 'expense',
      'description': 'Legacy food',
      'amount_cents': 12550,
      'date': DateTime(2027, 1, 1, 12, 30).toIso8601String(),
      'paid_by': 'friend',
    });
    await db.insert('settings', {'key': 'mode', 'value': 'shared'});
    await db.close();
  }

  test(
    'upgrades v1 to v2 keeping rows, settings and adding item columns',
    () async {
      await createVersion1Database();

      final db = await openAppDatabaseAt(dbPath, factory: databaseFactoryFfi);
      addTearDown(db.close);

      final repo = SqfliteTransactionRepository(db);
      final rows = await repo.listAll();
      expect(rows.length, 1);

      final legacy = rows.single;
      expect(legacy.type, TransactionType.expense);
      expect(legacy.description, 'Legacy food');
      expect(legacy.amountCents, 12550);
      expect(legacy.occurredAt, DateTime(2027, 1, 1, 12, 30));
      expect(legacy.paidBy, Payer.friend);
      expect(legacy.quantityMilli, isNull);
      expect(legacy.unitPriceCents, isNull);
      expect(legacy.hasItemDetails, isFalse);

      final settings = await db.query(
        'settings',
        where: 'key = ?',
        whereArgs: ['mode'],
      );
      expect(settings.single['value'], 'shared');

      // New v2 expenses with quantity and price can be saved.
      final saved = await repo.insert(
        MoneyTransaction.expense(
          itemName: 'Sugar',
          quantityMilli: 1500,
          unitPriceCents: 20000,
          occurredAt: DateTime(2027, 1, 2, 9, 15),
        ),
      );
      expect(saved.id, 2);
      expect(saved.amountCents, 30000);
    },
  );
}
