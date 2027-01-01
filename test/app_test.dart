import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wechiye/app/app.dart';
import 'package:wechiye/core/ethiopian_calendar/ethiopian_date.dart';
import 'package:wechiye/features/sharing/data/settings_repository.dart';
import 'package:wechiye/features/transactions/data/money_transaction.dart';
import 'package:wechiye/features/transactions/presentation/view_models/transactions_controller.dart';

import 'helpers/fakes.dart';

/// Gregorian DateTime for an Ethiopian date and local time.
DateTime _at(int year, int month, int day, {int hour = 12, int minute = 0}) {
  final g = EthiopianDate(year, month, day).toGregorian();
  return DateTime(g.year, g.month, g.day, hour, minute);
}

MoneyTransaction _expense({
  int? id,
  String itemName = 'Item',
  int quantityMilli = 1000,
  int unitPriceCents = 10000,
  required DateTime occurredAt,
  Payer paidBy = Payer.me,
}) {
  return MoneyTransaction.expense(
    id: id,
    itemName: itemName,
    quantityMilli: quantityMilli,
    unitPriceCents: unitPriceCents,
    occurredAt: occurredAt,
    paidBy: paidBy,
  );
}

Future<TransactionsController> _pumpApp(
  WidgetTester tester, {
  InMemoryTransactionRepository? repo,
  InMemorySettingsRepository? settings,
}) async {
  final controller = TransactionsController(
    transactions: repo ?? InMemoryTransactionRepository(),
    settings: settings ?? InMemorySettingsRepository(),
    // Friday 23 Tahsas 2019, 3:30 PM.
    clock: () => DateTime(2027, 1, 1, 15, 30),
  );
  await tester.pumpWidget(App(controller: controller));
  await tester.pumpAndSettle();
  return controller;
}

String _textOf(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(ValueKey(key))).data!;

String _fieldText(WidgetTester tester, String key) =>
    tester.widget<TextFormField>(find.byKey(ValueKey(key))).controller!.text;

/// Scrolls the form if needed, then taps a button with [label].
Future<void> _tapButton(WidgetTester tester, String label) async {
  final button = find.text(label);
  if (button.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      button,
      150,
      scrollable: find.byType(Scrollable).first,
    );
  } else {
    await tester.ensureVisible(button);
  }
  await tester.pumpAndSettle();
  await tester.tap(button);
}

void main() {
  testWidgets(
    'home opens on today in the Ethiopian calendar with zero totals',
    (tester) async {
      await _pumpApp(tester);

      expect(find.text('Friday 23 Tahsas 2019'), findsOneWidget);
      expect(find.text('Tahsas 2019 · Week 4'), findsOneWidget);
      expect(find.text('No items on 23 Tahsas 2019'), findsOneWidget);
      expect(_textOf(tester, 'day-total'), '0.00 birr');
      expect(_textOf(tester, 'week-total'), '0.00 birr');
      expect(_textOf(tester, 'month-total'), '0.00 birr');

      // No Gregorian month name or Gregorian year is shown anywhere.
      expect(find.textContaining('January'), findsNothing);
      expect(find.textContaining('2027'), findsNothing);
    },
  );

  testWidgets(
    'add, edit and delete an expense with quantity, price and automatic total',
    (tester) async {
      final repo = InMemoryTransactionRepository();
      await _pumpApp(tester, repo: repo);

      // ---- Add ----
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      expect(find.text('Add expense'), findsOneWidget);

      // Date opens on today and time defaults to now.
      expect(find.text('Friday 23 Tahsas 2019'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('time-field')),
          matching: find.text('3:30 PM'),
        ),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const ValueKey('item-name-field')),
        'Sugar',
      );
      await tester.enterText(
        find.byKey(const ValueKey('quantity-field')),
        '1.5',
      );
      await tester.enterText(
        find.byKey(const ValueKey('unit-price-field')),
        '200',
      );
      await tester.pump();

      // Total is calculated automatically: 1.5 x 200.00 = 300.00 birr.
      expect(_textOf(tester, 'auto-total'), '300.00 birr');

      await _tapButton(tester, 'Save transaction');
      await tester.pumpAndSettle();

      expect(find.text('Transaction added'), findsOneWidget);
      expect(find.text('Sugar'), findsOneWidget);
      expect(find.text('3:30 PM · 1.5 × 200.00 birr'), findsOneWidget);
      // Month balance headline and the list tile show the negative amount.
      expect(find.text('-300.00 birr'), findsNWidgets(2));
      expect(_textOf(tester, 'day-total'), '300.00 birr');
      expect(_textOf(tester, 'week-total'), '300.00 birr');
      expect(_textOf(tester, 'month-total'), '300.00 birr');

      final saved = repo.items.single;
      expect(saved.type, TransactionType.expense);
      expect(saved.description, 'Sugar');
      expect(saved.quantityMilli, 1500);
      expect(saved.unitPriceCents, 20000);
      expect(saved.amountCents, 30000);
      expect(saved.occurredAt, DateTime(2027, 1, 1, 15, 30));

      // ---- Edit ----
      await tester.tap(find.text('Sugar'));
      await tester.pumpAndSettle();
      expect(find.text('Edit transaction'), findsOneWidget);
      expect(_fieldText(tester, 'item-name-field'), 'Sugar');
      expect(_fieldText(tester, 'quantity-field'), '1.5');
      expect(_fieldText(tester, 'unit-price-field'), '200.00');

      await tester.enterText(find.byKey(const ValueKey('quantity-field')), '2');
      await tester.pump();
      expect(_textOf(tester, 'auto-total'), '400.00 birr');

      await _tapButton(tester, 'Save changes');
      await tester.pumpAndSettle();

      expect(find.text('Transaction updated'), findsOneWidget);
      expect(find.text('3:30 PM · 2 × 200.00 birr'), findsOneWidget);
      expect(repo.items.single.amountCents, 40000);
      expect(_textOf(tester, 'day-total'), '400.00 birr');
      expect(_textOf(tester, 'week-total'), '400.00 birr');
      expect(_textOf(tester, 'month-total'), '400.00 birr');

      // ---- Delete ----
      await tester.tap(find.text('Sugar'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete transaction?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Transaction deleted'), findsOneWidget);
      expect(repo.items, isEmpty);
      expect(find.text('No items on 23 Tahsas 2019'), findsOneWidget);
      expect(_textOf(tester, 'day-total'), '0.00 birr');
      expect(_textOf(tester, 'week-total'), '0.00 birr');
      expect(_textOf(tester, 'month-total'), '0.00 birr');
    },
  );

  testWidgets('expense and income forms show validation messages', (
    tester,
  ) async {
    await _pumpApp(tester);

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    await _tapButton(tester, 'Save transaction');
    await tester.pumpAndSettle();

    expect(find.text('Enter the item name'), findsOneWidget);
    expect(find.text('Enter quantity, e.g. 1.5'), findsOneWidget);
    expect(find.text('Enter a valid price'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('quantity-field')), '0');
    await tester.enterText(find.byKey(const ValueKey('unit-price-field')), '0');
    await _tapButton(tester, 'Save transaction');
    await tester.pumpAndSettle();
    expect(find.text('Quantity must be more than 0'), findsOneWidget);
    expect(find.text('Price must be more than 0'), findsOneWidget);

    // Income needs only description and amount.
    await tester.tap(find.text('Income'));
    await tester.pumpAndSettle();
    expect(find.text('Add income'), findsOneWidget);
    await _tapButton(tester, 'Save transaction');
    await tester.pumpAndSettle();

    expect(find.text('Enter a description'), findsOneWidget);
    expect(
      find.text('Enter a valid amount, like 150 or 150.50'),
      findsOneWidget,
    );
  });

  testWidgets(
    'income needs only description, amount, date and time; totals count expenses',
    (tester) async {
      final repo = InMemoryTransactionRepository();
      await _pumpApp(tester, repo: repo);

      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Income'));
      await tester.pumpAndSettle();

      expect(find.text('Add income'), findsOneWidget);
      expect(find.byKey(const ValueKey('description-field')), findsOneWidget);
      expect(find.byKey(const ValueKey('amount-field')), findsOneWidget);
      expect(find.byKey(const ValueKey('item-name-field')), findsNothing);
      expect(find.byKey(const ValueKey('quantity-field')), findsNothing);
      expect(find.text('Friday 23 Tahsas 2019'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('time-field')),
          matching: find.text('3:30 PM'),
        ),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const ValueKey('description-field')),
        'Salary',
      );
      await tester.enterText(
        find.byKey(const ValueKey('amount-field')),
        '15000',
      );
      await _tapButton(tester, 'Save transaction');
      await tester.pumpAndSettle();

      expect(find.text('Transaction added'), findsOneWidget);
      expect(find.text('Salary'), findsOneWidget);
      expect(find.text('3:30 PM'), findsOneWidget);
      expect(find.text('+15,000.00 birr'), findsOneWidget);

      final saved = repo.items.single;
      expect(saved.type, TransactionType.income);
      expect(saved.description, 'Salary');
      expect(saved.amountCents, 1500000);
      expect(saved.occurredAt, DateTime(2027, 1, 1, 15, 30));
      expect(saved.quantityMilli, isNull);
      expect(saved.unitPriceCents, isNull);

      // Spending totals ignore income.
      expect(_textOf(tester, 'day-total'), '0.00 birr');
      expect(_textOf(tester, 'week-total'), '0.00 birr');
      expect(_textOf(tester, 'month-total'), '0.00 birr');
    },
  );

  testWidgets(
    'date is chosen Year -> Month -> Week -> Day and Next week moves to the next month',
    (tester) async {
      final repo = InMemoryTransactionRepository();
      final controller = await _pumpApp(tester, repo: repo);

      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('date-field')));
      await tester.pumpAndSettle();

      expect(find.text('Choose year'), findsOneWidget);
      expect(find.text('Friday 23 Tahsas 2019'), findsOneWidget);

      await tester.tap(find.text('2019'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tahsas'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Week 5'));
      await tester.tap(find.text('Week 5'));
      await tester.pumpAndSettle();

      expect(find.text('Tahsas 2019 · Week 5 · Days 29–30'), findsOneWidget);
      expect(find.byKey(const ValueKey('pick-day-29')), findsOneWidget);
      expect(find.byKey(const ValueKey('pick-day-30')), findsOneWidget);

      // Last week of Tahsas -> Next week opens Tir, week 1.
      await tester.tap(find.text('Next week'));
      await tester.pumpAndSettle();
      expect(find.text('Tir 2019 · Week 1 · Days 1–7'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('pick-day-1')));
      await tester.pumpAndSettle();

      final tirFirst = formatEthiopianDateWithWeekday(
        const EthiopianDate(2019, 5, 1),
      );
      expect(find.text(tirFirst), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('item-name-field')),
        'Bread',
      );
      await tester.enterText(find.byKey(const ValueKey('quantity-field')), '1');
      await tester.enterText(
        find.byKey(const ValueKey('unit-price-field')),
        '10',
      );
      await _tapButton(tester, 'Save transaction');
      await tester.pumpAndSettle();

      expect(find.text('Bread'), findsOneWidget);
      expect(repo.items.single.occurredAt, DateTime(2027, 1, 9, 15, 30));
      // Home moved to the Ethiopian day of the new expense.
      expect(controller.selectedDate, const EthiopianDate(2019, 5, 1));
      expect(find.text(tirFirst), findsOneWidget);
      expect(_textOf(tester, 'day-total'), '10.00 birr');
    },
  );

  testWidgets('shared mode settlement uses Ethiopian months', (tester) async {
    final repo = InMemoryTransactionRepository();
    final settings = InMemorySettingsRepository();
    repo.items.addAll([
      _expense(
        id: 1,
        itemName: 'My month',
        unitPriceCents: 300000,
        occurredAt: _at(2019, 3, 10),
        paidBy: Payer.me,
      ),
      _expense(
        id: 2,
        itemName: 'Friend month',
        unitPriceCents: 200000,
        occurredAt: _at(2019, 4, 10),
        paidBy: Payer.friend,
      ),
    ]);

    await _pumpApp(tester, repo: repo, settings: settings);

    await tester.tap(find.byTooltip('Sharing & settlement'));
    await tester.pumpAndSettle();
    expect(find.text('Single mode'), findsOneWidget);

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();

    expect(settings.mode, AppMode.shared);
    // Default period: previous Ethiopian month .. selected Ethiopian month.
    expect(find.text('Hidar 2019'), findsWidgets);
    expect(find.text('Tahsas 2019'), findsWidgets);
    expect(find.text('Friend pays you'), findsOneWidget);
    expect(find.text('1,000.00 birr'), findsOneWidget);
    expect(find.text('You paid'), findsOneWidget);
    expect(find.text('Friend paid'), findsOneWidget);

    // Pick To month = Hidar 2019 through the Ethiopian month picker.
    await tester.tap(find.widgetWithText(InputDecorator, 'Tahsas 2019'));
    await tester.pumpAndSettle();
    expect(find.text('Choose year'), findsOneWidget);
    await tester.tap(find.text('2019'));
    await tester.pumpAndSettle();
    expect(find.text('Choose month · 2019'), findsOneWidget);
    await tester.tap(find.text('Hidar'));
    await tester.pumpAndSettle();

    // Only the 3,000 birr expense in Hidar is in the period now.
    expect(find.text('Friend pays you'), findsOneWidget);
    expect(find.text('3,000.00 birr'), findsWidgets);
    expect(find.text('Tahsas 2019'), findsNothing);
  });

  testWidgets('time starts at now and can be changed with the time picker', (
    tester,
  ) async {
    final repo = InMemoryTransactionRepository();
    await _pumpApp(tester, repo: repo);

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('item-name-field')),
      'Tea',
    );
    await tester.enterText(find.byKey(const ValueKey('quantity-field')), '1');
    await tester.enterText(find.byKey(const ValueKey('unit-price-field')), '5');

    // Default time is now (3:30 PM); change it to 9:15 AM.
    await tester.tap(find.byKey(const ValueKey('time-field')));
    await tester.pumpAndSettle();
    expect(find.text('Select time'), findsOneWidget);
    await tester.tap(find.byTooltip('Switch to text input mode'));
    await tester.pumpAndSettle();

    final timeFields = find.byType(TextField);
    await tester.enterText(timeFields.at(3), '9');
    await tester.enterText(timeFields.at(4), '15');
    await tester.tap(find.text('AM'));
    await tester.pump();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('time-field')),
        matching: find.text('9:15 AM'),
      ),
      findsOneWidget,
    );

    await _tapButton(tester, 'Save transaction');
    await tester.pumpAndSettle();

    expect(find.text('9:15 AM · 1 × 5.00 birr'), findsOneWidget);
    expect(repo.items.single.occurredAt, DateTime(2027, 1, 1, 9, 15));
  });

  testWidgets('home, form and sharing fit a narrow phone screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = InMemoryTransactionRepository();
    repo.items.add(
      _expense(
        id: 1,
        itemName: 'A long item name that should not break the layout',
        quantityMilli: 1500,
        unitPriceCents: 20000,
        occurredAt: _at(2019, 4, 23, hour: 12),
      ),
    );
    await _pumpApp(tester, repo: repo);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Sharing & settlement'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('shared mode form records who paid', (tester) async {
    final repo = InMemoryTransactionRepository();
    final settings = InMemorySettingsRepository()..mode = AppMode.shared;
    await _pumpApp(tester, repo: repo, settings: settings);

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Paid by'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('item-name-field')),
      'Oil',
    );
    await tester.enterText(find.byKey(const ValueKey('quantity-field')), '2');
    await tester.enterText(
      find.byKey(const ValueKey('unit-price-field')),
      '150',
    );
    await tester.tap(find.text('Friend'));
    await tester.pump();
    expect(_textOf(tester, 'auto-total'), '300.00 birr');

    await _tapButton(tester, 'Save transaction');
    await tester.pumpAndSettle();

    expect(repo.items.single.paidBy, Payer.friend);
    expect(
      find.text('3:30 PM · 2 × 150.00 birr · Paid by friend'),
      findsOneWidget,
    );
  });
}
