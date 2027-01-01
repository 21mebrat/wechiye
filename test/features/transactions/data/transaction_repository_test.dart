import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:wechiye/core/db/app_database.dart';
import 'package:wechiye/features/transactions/data/money_transaction.dart';
import 'package:wechiye/features/transactions/data/transaction_repository.dart';

void main() {
  sqfliteFfiInit();

  late Database db;
  late SqfliteTransactionRepository repo;

  setUp(() async {
    db = await openAppDatabaseAt(
      inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );
    repo = SqfliteTransactionRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  MoneyTransaction tx({
    TransactionType type = TransactionType.expense,
    String description = 'Food',
    int amountCents = 12550,
    DateTime? date,
    Payer paidBy = Payer.me,
  }) {
    return MoneyTransaction(
      type: type,
      description: description,
      amountCents: amountCents,
      date: date ?? DateTime(2027, 1, 10),
      paidBy: paidBy,
    );
  }

  test('starts empty', () async {
    expect(await repo.listAll(), isEmpty);
  });

  test('insert assigns an id and round-trips every field', () async {
    final saved = await repo.insert(
      tx(
        type: TransactionType.income,
        description: 'Salary',
        amountCents: 1500000,
        date: DateTime(2027, 1, 5),
        paidBy: Payer.friend,
      ),
    );

    expect(saved.id, 1);

    final rows = await repo.listAll();
    expect(rows.length, 1);
    final row = rows.single;
    expect(row.id, 1);
    expect(row.type, TransactionType.income);
    expect(row.description, 'Salary');
    expect(row.amountCents, 1500000);
    expect(row.date, DateTime(2027, 1, 5));
    expect(row.paidBy, Payer.friend);
  });

  test('listAll orders by date newest first, then newest id', () async {
    await repo.insert(tx(description: 'old', date: DateTime(2026, 12, 31)));
    await repo.insert(
      tx(description: 'jan first', date: DateTime(2027, 1, 10)),
    );
    await repo.insert(
      tx(description: 'jan second', date: DateTime(2027, 1, 10)),
    );
    await repo.insert(tx(description: 'feb', date: DateTime(2027, 2, 1)));

    final rows = await repo.listAll();
    expect(rows.map((t) => t.description), [
      'feb',
      'jan second',
      'jan first',
      'old',
    ]);
  });

  test('update changes the stored row', () async {
    final saved = await repo.insert(tx(description: 'Food', amountCents: 1000));

    await repo.update(
      saved.copyWith(
        description: 'Groceries',
        amountCents: 250000,
        date: DateTime(2027, 2, 3),
        paidBy: Payer.friend,
      ),
    );

    final row = (await repo.listAll()).single;
    expect(row.id, saved.id);
    expect(row.description, 'Groceries');
    expect(row.amountCents, 250000);
    expect(row.date, DateTime(2027, 2, 3));
    expect(row.paidBy, Payer.friend);
  });

  test('update without an id throws', () async {
    expect(() => repo.update(tx()), throwsArgumentError);
  });

  test('delete removes the row and keeps the others', () async {
    final first = await repo.insert(tx(description: 'first'));
    final second = await repo.insert(tx(description: 'second'));

    await repo.delete(first.id!);

    final rows = await repo.listAll();
    expect(rows.map((t) => t.description), ['second']);
    expect(rows.single.id, second.id);
  });

  test('database rejects amounts that are not positive', () async {
    // The CHECK constraint protects the data even if the UI has a bug.
    expect(
      () => repo.insert(tx(amountCents: 0)),
      throwsA(isA<DatabaseException>()),
    );
  });
}
