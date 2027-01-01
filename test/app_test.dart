import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wechiye/app/app.dart';
import 'package:wechiye/features/sharing/data/settings_repository.dart';
import 'package:wechiye/features/transactions/data/money_transaction.dart';
import 'package:wechiye/features/transactions/logic/month.dart';
import 'package:wechiye/features/transactions/presentation/view_models/transactions_controller.dart';

import 'helpers/fakes.dart';

Future<TransactionsController> _pumpApp(
  WidgetTester tester, {
  InMemoryTransactionRepository? repo,
  InMemorySettingsRepository? settings,
}) async {
  final controller = TransactionsController(
    transactions: repo ?? InMemoryTransactionRepository(),
    settings: settings ?? InMemorySettingsRepository(),
  );
  await tester.pumpWidget(App(controller: controller));
  await tester.pumpAndSettle();
  return controller;
}

void main() {
  testWidgets('add, edit and delete a transaction', (tester) async {
    final repo = InMemoryTransactionRepository();
    await _pumpApp(tester, repo: repo);

    final monthLabel = formatMonth(DateTime.now());
    expect(find.text('No transactions in $monthLabel'), findsOneWidget);

    // Add
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Add transaction'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '125.50');
    await tester.enterText(fields.at(1), 'Groceries');
    await tester.ensureVisible(find.text('Save transaction'));
    await tester.tap(find.text('Save transaction'));
    await tester.pumpAndSettle();

    expect(find.text('Transaction added'), findsOneWidget);
    expect(find.text('Groceries'), findsOneWidget);
    // The balance headline and the list tile both show the negative amount.
    expect(find.text('-125.50 birr'), findsNWidgets(2));
    expect(repo.items.single.amountCents, 12550);
    expect(repo.items.single.type, TransactionType.expense);

    // Edit
    await tester.tap(find.text('Groceries'));
    await tester.pumpAndSettle();
    expect(find.text('Edit transaction'), findsOneWidget);
    expect(find.text('125.50'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), '100');
    await tester.ensureVisible(find.text('Save changes'));
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(find.text('Transaction updated'), findsOneWidget);
    expect(find.text('-100.00 birr'), findsNWidgets(2));
    expect(repo.items.single.amountCents, 10000);

    // Delete
    await tester.tap(find.text('Groceries'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete transaction?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Transaction deleted'), findsOneWidget);
    expect(repo.items, isEmpty);
    expect(find.text('No transactions in $monthLabel'), findsOneWidget);
  });

  testWidgets('month arrows change the visible month and return to today', (
    tester,
  ) async {
    final repo = InMemoryTransactionRepository();
    final now = DateTime.now();
    repo.items.add(
      MoneyTransaction(
        id: 1,
        type: TransactionType.income,
        description: 'Salary',
        amountCents: 1500000,
        date: DateTime(now.year, now.month, 2),
      ),
    );
    await _pumpApp(tester, repo: repo);

    expect(find.text('Salary'), findsOneWidget);
    expect(find.text('+15,000.00 birr'), findsOneWidget);

    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();

    final previousMonth = DateTime(now.year, now.month - 1);
    expect(find.text('Salary'), findsNothing);
    expect(
      find.text('No transactions in ${formatMonth(previousMonth)}'),
      findsOneWidget,
    );
    expect(find.text('Back to this month'), findsOneWidget);

    await tester.tap(find.text('Back to this month'));
    await tester.pumpAndSettle();
    expect(find.text('Salary'), findsOneWidget);
    expect(find.text('Back to this month'), findsNothing);
  });

  testWidgets('form shows validation messages for empty input', (tester) async {
    await _pumpApp(tester);

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save transaction'));
    await tester.tap(find.text('Save transaction'));
    await tester.pumpAndSettle();

    expect(
      find.text('Enter a valid amount, like 150 or 150.50'),
      findsOneWidget,
    );
    expect(find.text('Add a short description'), findsOneWidget);
  });

  testWidgets('shared mode computes the settlement over two months', (
    tester,
  ) async {
    final repo = InMemoryTransactionRepository();
    final settings = InMemorySettingsRepository();
    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month, 10);
    final previousMonth = DateTime(now.year, now.month - 1, 10);

    repo.items.add(
      MoneyTransaction(
        id: 1,
        type: TransactionType.expense,
        description: 'My month',
        amountCents: 300000,
        date: previousMonth,
        paidBy: Payer.me,
      ),
    );
    repo.items.add(
      MoneyTransaction(
        id: 2,
        type: TransactionType.expense,
        description: 'Friend month',
        amountCents: 200000,
        date: currentMonth,
        paidBy: Payer.friend,
      ),
    );

    await _pumpApp(tester, repo: repo, settings: settings);

    await tester.tap(find.byTooltip('Sharing & settlement'));
    await tester.pumpAndSettle();
    expect(find.text('Single mode'), findsOneWidget);

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();

    expect(settings.mode, AppMode.shared);
    expect(find.text('Friend pays you'), findsOneWidget);
    expect(find.text('1,000.00 birr'), findsOneWidget);
    expect(find.text('You paid'), findsOneWidget);
    expect(find.text('Friend paid'), findsOneWidget);
  });
}
