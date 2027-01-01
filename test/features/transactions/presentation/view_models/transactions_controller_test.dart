import 'package:flutter_test/flutter_test.dart';
import 'package:wechiye/core/ethiopian_calendar/ethiopian_date.dart';
import 'package:wechiye/features/sharing/data/settings_repository.dart';
import 'package:wechiye/features/transactions/data/money_transaction.dart';
import 'package:wechiye/features/transactions/presentation/view_models/transactions_controller.dart';

import '../../../../helpers/fakes.dart';

/// Gregorian DateTime for an Ethiopian date and local time.
DateTime _at(int year, int month, int day, {int hour = 12, int minute = 0}) {
  final g = EthiopianDate(year, month, day).toGregorian();
  return DateTime(g.year, g.month, g.day, hour, minute);
}

MoneyTransaction _expense({
  String itemName = 'Food',
  int amountCents = 10000,
  required DateTime occurredAt,
  Payer paidBy = Payer.me,
}) {
  return MoneyTransaction.expense(
    itemName: itemName,
    quantityMilli: 1000,
    unitPriceCents: amountCents,
    occurredAt: occurredAt,
    paidBy: paidBy,
  );
}

MoneyTransaction _income({
  String description = 'Salary',
  int amountCents = 100000,
  required DateTime occurredAt,
}) {
  return MoneyTransaction(
    type: TransactionType.income,
    description: description,
    amountCents: amountCents,
    occurredAt: occurredAt,
  );
}

void main() {
  late InMemoryTransactionRepository repo;
  late InMemorySettingsRepository settings;
  late TransactionsController controller;

  // 1 January 2027 is Friday 23 Tahsas 2019 (week 4: days 22-28).
  DateTime fixedClock() => DateTime(2027, 1, 1, 15, 30);

  setUp(() {
    repo = InMemoryTransactionRepository();
    settings = InMemorySettingsRepository();
    controller = TransactionsController(
      transactions: repo,
      settings: settings,
      clock: fixedClock,
    );
  });

  test('load reads data, opens on today in the Ethiopian calendar and totals day, week and month', () async {
    repo.items.addAll([
      _income(
        description: 'Salary',
        amountCents: 1500000,
        occurredAt: _at(2019, 4, 23, hour: 9),
      ).copyWith(id: 1),
      _expense(
        itemName: 'Rent',
        amountCents: 300000,
        occurredAt: _at(2019, 4, 23, hour: 12),
      ).copyWith(id: 2),
      _expense(
        itemName: 'Week later',
        amountCents: 50000,
        occurredAt: _at(2019, 4, 25),
      ).copyWith(id: 3),
      _expense(
        itemName: 'Earlier this month',
        amountCents: 70000,
        occurredAt: _at(2019, 4, 10),
      ).copyWith(id: 4),
      _expense(
        itemName: 'Last month',
        amountCents: 40000,
        occurredAt: _at(2019, 1, 1),
      ).copyWith(id: 5),
      _expense(
        itemName: 'Next month',
        amountCents: 90000,
        occurredAt: _at(2019, 5, 1),
      ).copyWith(id: 6),
    ]);
    settings.mode = AppMode.shared;

    await controller.load();

    expect(controller.loading, isFalse);
    expect(controller.loadError, isNull);
    expect(controller.all.length, 6);
    expect(controller.isShared, isTrue);
    expect(controller.today, const EthiopianDate(2019, 4, 23));
    expect(controller.selectedDate, const EthiopianDate(2019, 4, 23));
    expect(controller.isToday, isTrue);
    expect(controller.selectedMonth, const EthiopianMonth(2019, 4));

    // The day lists income and expenses, newest time first.
    expect(controller.dayTransactions.map((t) => t.description), [
      'Rent',
      'Salary',
    ]);
    expect(controller.dayExpenseCents, 300000);
    // Week 4 is days 22-28.
    expect(controller.weekExpenseCents, 350000);
    // Tahsas 2019 is days 1-30.
    expect(controller.monthExpenseCents, 420000);
    expect(controller.summary.incomeCents, 1500000);
    expect(controller.summary.expenseCents, 420000);
    expect(controller.summary.balanceCents, 1080000);
  });

  test('load failure is exposed and retry clears it', () async {
    repo.failOnList = true;
    await controller.load();
    expect(controller.loadError, isNotNull);
    expect(controller.loading, isFalse);

    repo.failOnList = false;
    repo.items.add(_expense(occurredAt: _at(2019, 4, 23)).copyWith(id: 1));
    await controller.load();
    expect(controller.loadError, isNull);
    expect(controller.all.length, 1);
  });

  test('addTransaction assigns an id, switches to its Ethiopian day and updates totals', () async {
    await controller.load();
    await controller.addTransaction(
      _expense(
        itemName: 'Teff',
        amountCents: 30000,
        occurredAt: _at(2019, 1, 1, hour: 10),
      ),
    );
    await controller.addTransaction(
      _income(
        description: 'Gift',
        amountCents: 100000,
        occurredAt: _at(2019, 1, 1, hour: 11),
      ),
    );

    expect(repo.items.length, 2);
    expect(controller.selectedDate, const EthiopianDate(2019, 1, 1));
    expect(controller.isToday, isFalse);
    expect(controller.selectedMonth, const EthiopianMonth(2019, 1));
    expect(controller.dayTransactions.map((t) => t.description), [
      'Gift',
      'Teff',
    ]);
    expect(controller.dayExpenseCents, 30000);
    expect(controller.weekExpenseCents, 30000);
    expect(controller.monthExpenseCents, 30000);
    expect(controller.summary.incomeCents, 100000);
    expect(controller.summary.expenseCents, 30000);
    expect(controller.summary.balanceCents, 70000);
  });

  test(
    'updateTransaction saves, re-sorts by time and moves to the edited day',
    () async {
      await controller.load();
      await controller.addTransaction(
        _expense(itemName: 'A', occurredAt: _at(2019, 4, 23, hour: 10)),
      );
      await controller.addTransaction(
        _expense(itemName: 'B', occurredAt: _at(2019, 4, 23, hour: 12)),
      );
      controller.selectDate(const EthiopianDate(2019, 4, 23));

      // B is later in the day, so it comes first.
      expect(controller.dayTransactions.map((t) => t.description), ['B', 'A']);

      final a = controller.all.firstWhere((t) => t.description == 'A');
      await controller.updateTransaction(
        a.copyWith(
          description: 'A edited',
          occurredAt: _at(2019, 4, 24, hour: 13),
        ),
      );

      expect(controller.selectedDate, const EthiopianDate(2019, 4, 24));
      expect(controller.dayTransactions.map((t) => t.description), [
        'A edited',
      ]);
      expect(
        repo.items.firstWhere((t) => t.id == a.id).description,
        'A edited',
      );
    },
  );

  test(
    'deleteTransaction removes the transaction from day and totals',
    () async {
      await controller.load();
      await controller.addTransaction(
        _expense(
          itemName: 'A',
          amountCents: 10000,
          occurredAt: _at(2019, 4, 23),
        ),
      );
      await controller.addTransaction(
        _expense(
          itemName: 'B',
          amountCents: 25000,
          occurredAt: _at(2019, 4, 23),
        ),
      );
      final a = controller.all.firstWhere((t) => t.description == 'A');

      await controller.deleteTransaction(a.id!);

      expect(controller.dayTransactions.map((t) => t.description), ['B']);
      expect(controller.dayExpenseCents, 25000);
      expect(controller.weekExpenseCents, 25000);
      expect(controller.monthExpenseCents, 25000);
      expect(controller.summary.expenseCents, 25000);
      expect(repo.items.length, 1);
    },
  );

  test('selectDate and day navigation cross Ethiopian month and leap Pagume boundaries', () async {
    await controller.load();

    controller.selectDate(const EthiopianDate(2019, 4, 30));
    controller.nextDay();
    expect(controller.selectedDate, const EthiopianDate(2019, 5, 1));

    controller.previousDay();
    expect(controller.selectedDate, const EthiopianDate(2019, 4, 30));

    // 2019 is an Ethiopian leap year, so Pagume has 6 days.
    controller.selectDate(const EthiopianDate(2019, 13, 6));
    controller.nextDay();
    expect(controller.selectedDate, const EthiopianDate(2020, 1, 1));

    controller.previousDay();
    expect(controller.selectedDate, const EthiopianDate(2019, 13, 6));

    controller.goToToday();
    expect(controller.selectedDate, const EthiopianDate(2019, 4, 23));
    expect(controller.isToday, isTrue);
  });

  test('week totals cover days 29-30 only and Pagume is one week', () async {
    repo.items.addAll([
      _expense(amountCents: 1000, occurredAt: _at(2019, 4, 29)).copyWith(id: 1),
      _expense(amountCents: 2000, occurredAt: _at(2019, 4, 30)).copyWith(id: 2),
      _expense(amountCents: 4000, occurredAt: _at(2019, 5, 1)).copyWith(id: 3),
      _expense(amountCents: 8000, occurredAt: _at(2019, 13, 1)).copyWith(id: 4),
      _expense(
        amountCents: 16000,
        occurredAt: _at(2019, 13, 6),
      ).copyWith(id: 5),
      _expense(amountCents: 32000, occurredAt: _at(2020, 1, 1)).copyWith(id: 6),
    ]);
    await controller.load();

    controller.selectDate(const EthiopianDate(2019, 4, 29));
    expect(controller.weekExpenseCents, 3000);
    expect(controller.monthExpenseCents, 3000);

    controller.selectDate(const EthiopianDate(2019, 13, 1));
    expect(controller.weekExpenseCents, 24000);
    expect(controller.monthExpenseCents, 24000);
  });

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
