import 'package:flutter_test/flutter_test.dart';
import 'package:wechiye/features/sharing/data/settings_repository.dart';
import 'package:wechiye/features/transactions/data/money_transaction.dart';
import 'package:wechiye/features/transactions/presentation/view_models/transactions_controller.dart';

import '../../../../helpers/fakes.dart';

MoneyTransaction _tx({
  TransactionType type = TransactionType.expense,
  String description = 'Food',
  int amountCents = 10000,
  required DateTime date,
  Payer paidBy = Payer.me,
}) {
  return MoneyTransaction(
    type: type,
    description: description,
    amountCents: amountCents,
    date: date,
    paidBy: paidBy,
  );
}

void main() {
  late InMemoryTransactionRepository repo;
  late InMemorySettingsRepository settings;
  late TransactionsController controller;

  final now = DateTime.now();
  final thisMonth = DateTime(now.year, now.month, 5);
  final lastMonth = DateTime(now.year, now.month - 1, 5);

  setUp(() {
    repo = InMemoryTransactionRepository();
    settings = InMemorySettingsRepository();
    controller = TransactionsController(transactions: repo, settings: settings);
  });

  test('load reads transactions and mode', () async {
    repo.items.add(
      _tx(
        description: 'Salary',
        type: TransactionType.income,
        amountCents: 1500000,
        date: thisMonth,
      ).copyWith(id: 1),
    );
    repo.items.add(
      _tx(
        description: 'Rent',
        amountCents: 300000,
        date: thisMonth,
      ).copyWith(id: 2),
    );
    repo.items.add(
      _tx(
        description: 'Old',
        amountCents: 5000,
        date: lastMonth,
      ).copyWith(id: 3),
    );
    settings.mode = AppMode.shared;

    await controller.load();

    expect(controller.loading, isFalse);
    expect(controller.loadError, isNull);
    expect(controller.all.length, 3);
    expect(controller.isShared, isTrue);
    expect(controller.month, DateTime(now.year, now.month));
    // Same date: the newer id (Rent, id 2) comes first.
    expect(controller.visibleTransactions.map((t) => t.description), [
      'Rent',
      'Salary',
    ]);
    expect(controller.summary.incomeCents, 1500000);
    expect(controller.summary.expenseCents, 300000);
    expect(controller.summary.balanceCents, 1200000);
  });

  test('load failure is exposed and retry clears it', () async {
    repo.failOnList = true;
    await controller.load();
    expect(controller.loadError, isNotNull);
    expect(controller.loading, isFalse);

    repo.failOnList = false;
    repo.items.add(_tx(date: thisMonth).copyWith(id: 1));
    await controller.load();
    expect(controller.loadError, isNull);
    expect(controller.all.length, 1);
  });

  test(
    'addTransaction assigns id, updates totals and switches month',
    () async {
      await controller.load();
      await controller.addTransaction(
        _tx(description: 'Food', amountCents: 12550, date: lastMonth),
      );

      expect(repo.items.single.id, 1);
      expect(controller.all.single.description, 'Food');
      expect(controller.month, DateTime(now.year, now.month - 1));
      expect(controller.visibleTransactions.length, 1);
      expect(controller.summary.expenseCents, 12550);
    },
  );

  test(
    'addTransaction keeps the current month when the date is inside it',
    () async {
      await controller.load();
      await controller.addTransaction(_tx(date: thisMonth));
      expect(controller.month, DateTime(now.year, now.month));
      expect(controller.visibleTransactions.length, 1);
    },
  );

  test('updateTransaction saves and re-sorts by date', () async {
    await controller.load();
    await controller.addTransaction(_tx(description: 'A', date: thisMonth));
    await controller.addTransaction(_tx(description: 'B', date: thisMonth));
    controller.setMonth(thisMonth);

    // Initially B (newer id) comes first.
    expect(controller.visibleTransactions.map((t) => t.description), [
      'B',
      'A',
    ]);

    final a = controller.all.firstWhere((t) => t.description == 'A');
    await controller.updateTransaction(
      a.copyWith(
        description: 'A edited',
        date: DateTime(now.year, now.month, 20),
      ),
    );

    expect(controller.visibleTransactions.map((t) => t.description), [
      'A edited',
      'B',
    ]);
    expect(repo.items.firstWhere((t) => t.id == a.id).description, 'A edited');
  });

  test(
    'deleteTransaction removes the transaction from list and totals',
    () async {
      await controller.load();
      await controller.addTransaction(_tx(description: 'A', date: thisMonth));
      await controller.addTransaction(_tx(description: 'B', date: thisMonth));
      final a = controller.all.firstWhere((t) => t.description == 'A');

      await controller.deleteTransaction(a.id!);

      expect(controller.visibleTransactions.map((t) => t.description), ['B']);
      expect(controller.summary.expenseCents, 10000);
      expect(repo.items.length, 1);
    },
  );

  test(
    'month navigation moves one month and respects year boundaries',
    () async {
      await controller.load();
      controller.setMonth(DateTime(2027, 1, 20));
      expect(controller.month, DateTime(2027, 1));

      controller.previousMonth();
      expect(controller.month, DateTime(2026, 12));

      controller.nextMonth();
      controller.nextMonth();
      expect(controller.month, DateTime(2027, 2));

      controller.goToCurrentMonth();
      expect(controller.month, DateTime(now.year, now.month));
    },
  );

  test('setMode saves the mode and notifies listeners', () async {
    await controller.load();
    var notified = 0;
    controller.addListener(() => notified++);

    await controller.setMode(AppMode.shared);

    expect(controller.isShared, isTrue);
    expect(settings.mode, AppMode.shared);
    expect(notified, 1);
  });
}
