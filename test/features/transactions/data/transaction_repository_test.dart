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

  MoneyTransaction expense({
    String itemName = 'Food',
    int quantityMilli = 1500,
    int unitPriceCents = 837, // 1.5 x 8.37 = 12.555 -> 12.56 birr
    DateTime? occurredAt,
    Payer paidBy = Payer.me,
  }) {
    return MoneyTransaction.expense(
      itemName: itemName,
      quantityMilli: quantityMilli,
      unitPriceCents: unitPriceCents,
      occurredAt: occurredAt ?? DateTime(2027, 1, 10, 8, 30),
      paidBy: paidBy,
    );
  }

  MoneyTransaction income({
    String description = 'Salary',
    int amountCents = 1500000,
    DateTime? occurredAt,
    Payer paidBy = Payer.me,
  }) {
    return MoneyTransaction(
      type: TransactionType.income,
      description: description,
      amountCents: amountCents,
      occurredAt: occurredAt ?? DateTime(2027, 1, 10, 8, 30),
      paidBy: paidBy,
    );
  }

  test('starts empty', () async {
    expect(await repo.listAll(), isEmpty);
  });

  test('insert assigns an id and round-trips every income field', () async {
    final saved = await repo.insert(
      income(
        description: 'Salary',
        amountCents: 1500000,
        occurredAt: DateTime(2027, 1, 5, 14, 45),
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
    expect(row.occurredAt, DateTime(2027, 1, 5, 14, 45));
    expect(row.paidBy, Payer.friend);
    expect(row.quantityMilli, isNull);
    expect(row.unitPriceCents, isNull);
    expect(row.hasItemDetails, isFalse);
  });

  test(
    'insert an expense stores item, quantity, price and computed total',
    () async {
      final saved = await repo.insert(
        expense(
          itemName: 'Sugar',
          quantityMilli: 1500,
          unitPriceCents: 20000,
          occurredAt: DateTime(2027, 1, 10, 8, 30),
          paidBy: Payer.friend,
        ),
      );

      final row = (await repo.listAll()).single;
      expect(row.id, saved.id);
      expect(row.type, TransactionType.expense);
      expect(row.description, 'Sugar');
      expect(row.quantityMilli, 1500);
      expect(row.unitPriceCents, 20000);
      expect(row.amountCents, 30000);
      expect(row.occurredAt, DateTime(2027, 1, 10, 8, 30));
      expect(row.paidBy, Payer.friend);
      expect(row.hasItemDetails, isTrue);
    },
  );

  test(
    'listAll orders by date and time newest first, then newest id',
    () async {
      await repo.insert(
        expense(itemName: 'old', occurredAt: DateTime(2026, 12, 31, 23, 59)),
      );
      await repo.insert(
        expense(itemName: 'jan morning', occurredAt: DateTime(2027, 1, 10, 8)),
      );
      await repo.insert(
        expense(itemName: 'jan evening', occurredAt: DateTime(2027, 1, 10, 20)),
      );
      await repo.insert(
        expense(
          itemName: 'jan evening 2',
          occurredAt: DateTime(2027, 1, 10, 20),
        ),
      );
      await repo.insert(
        expense(itemName: 'feb', occurredAt: DateTime(2027, 2, 1, 0, 0)),
      );

      final rows = await repo.listAll();
      expect(rows.map((t) => t.description), [
        'feb',
        'jan evening 2',
        'jan evening',
        'jan morning',
        'old',
      ]);
    },
  );

  test('update changes the stored row', () async {
    final saved = await repo.insert(
      expense(itemName: 'Food', quantityMilli: 1000, unitPriceCents: 1000),
    );

    await repo.update(
      saved.copyWith(
        description: 'Groceries',
        quantityMilli: 2500,
        unitPriceCents: 10000,
        amountCents: 25000,
        occurredAt: DateTime(2027, 2, 3, 18, 0),
        paidBy: Payer.friend,
      ),
    );

    final row = (await repo.listAll()).single;
    expect(row.id, saved.id);
    expect(row.description, 'Groceries');
    expect(row.quantityMilli, 2500);
    expect(row.unitPriceCents, 10000);
    expect(row.amountCents, 25000);
    expect(row.occurredAt, DateTime(2027, 2, 3, 18, 0));
    expect(row.paidBy, Payer.friend);
  });

  test('update without an id throws', () async {
    expect(() => repo.update(expense()), throwsArgumentError);
  });

  test('delete removes the row and keeps the others', () async {
    final first = await repo.insert(expense(itemName: 'first'));
    final second = await repo.insert(expense(itemName: 'second'));

    await repo.delete(first.id!);

    final rows = await repo.listAll();
    expect(rows.map((t) => t.description), ['second']);
    expect(rows.single.id, second.id);
  });

  group('validation', () {
    test('expense without quantity or price is rejected', () {
      final bad = MoneyTransaction(
        type: TransactionType.expense,
        description: 'Food',
        amountCents: 1000,
        occurredAt: DateTime(2027, 1, 1),
      );
      expect(() => repo.insert(bad), throwsArgumentError);
    });

    test('expense with a total that does not match is rejected', () {
      final bad = expense(
        quantityMilli: 1000,
        unitPriceCents: 1000,
      ).copyWith(amountCents: 999);
      expect(() => repo.insert(bad), throwsArgumentError);
    });

    test('expense with zero quantity is rejected', () {
      expect(
        () => repo.insert(expense(quantityMilli: 0, unitPriceCents: 1000)),
        throwsArgumentError,
      );
    });

    test('expense whose total rounds to zero is rejected', () {
      // 0.001 x 0.01 birr = 0.00001 birr -> 0 cents.
      expect(
        () => repo.insert(expense(quantityMilli: 1, unitPriceCents: 1)),
        throwsArgumentError,
      );
    });

    test('income with zero amount is rejected', () {
      expect(() => repo.insert(income(amountCents: 0)), throwsArgumentError);
    });

    test('blank description is rejected', () {
      expect(() => repo.insert(expense(itemName: '   ')), throwsArgumentError);
    });
  });
}
