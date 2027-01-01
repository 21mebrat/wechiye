import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wechiye/core/ethiopian_calendar/ethiopian_date.dart';
import 'package:wechiye/core/ethiopian_calendar/ethiopian_date_picker.dart';

void main() {
  Future<void> openDatePicker(
    WidgetTester tester,
    EthiopianDate initialDate,
    void Function(EthiopianDate?) onResult,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  final picked = await showEthiopianDatePicker(
                    context,
                    initialDate: initialDate,
                  );
                  onResult(picked);
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'flows Year -> Month -> Week -> Day and returns the chosen date',
    (tester) async {
      EthiopianDate? picked;
      await openDatePicker(
        tester,
        const EthiopianDate(2019, 4, 23),
        (value) => picked = value,
      );

      // Opens on the initial date's year, month, week and day.
      expect(find.text('Choose year'), findsOneWidget);
      expect(find.text('Tahsas 2019 · Week 4 · Days 22–28'), findsOneWidget);
      expect(find.text('Friday 23 Tahsas 2019'), findsOneWidget);

      await tester.tap(find.text('2020'));
      await tester.pumpAndSettle();
      expect(find.text('Choose month'), findsOneWidget);
      expect(find.text('Meskerem 2020 · Week 1 · Days 1–7'), findsOneWidget);

      await tester.tap(find.text('Meskerem'));
      await tester.pumpAndSettle();
      expect(find.text('Choose week'), findsOneWidget);
      for (var week = 1; week <= 5; week++) {
        expect(find.text('Week $week'), findsOneWidget);
      }
      expect(find.text('Week 1'), findsOneWidget);

      await tester.tap(find.text('Week 1'));
      await tester.pumpAndSettle();
      expect(find.text('Choose day'), findsOneWidget);
      expect(find.text('Sunday 1'), findsOneWidget);
      expect(find.text('Monday 2'), findsOneWidget);
      // Only the 7 days that exist in week 1 are shown.
      for (var day = 1; day <= 7; day++) {
        expect(find.byKey(ValueKey('pick-day-$day')), findsOneWidget);
      }
      expect(find.byKey(const ValueKey('pick-day-8')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('pick-day-2')));
      await tester.pumpAndSettle();
      expect(picked, const EthiopianDate(2020, 1, 2));
    },
  );

  testWidgets('Next week goes to the next week, then to the next month', (
    tester,
  ) async {
    EthiopianDate? picked;
    await openDatePicker(
      tester,
      const EthiopianDate(2019, 4, 23),
      (value) => picked = value,
    );

    await tester.tap(find.text('2019'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tahsas'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Week 5'));
    await tester.tap(find.text('Week 5'));
    await tester.pumpAndSettle();

    expect(find.text('Tahsas 2019 · Week 5 · Days 29–30'), findsOneWidget);
    // Week 5 only has days 29 and 30.
    expect(find.byKey(const ValueKey('pick-day-29')), findsOneWidget);
    expect(find.byKey(const ValueKey('pick-day-30')), findsOneWidget);
    expect(find.byKey(const ValueKey('pick-day-28')), findsNothing);
    expect(find.byKey(const ValueKey('pick-day-1')), findsNothing);

    // Last week -> next month, week 1.
    await tester.tap(find.text('Next week'));
    await tester.pumpAndSettle();
    expect(find.text('Tir 2019 · Week 1 · Days 1–7'), findsOneWidget);
    expect(find.byKey(const ValueKey('pick-day-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('pick-day-7')), findsOneWidget);
    expect(find.byKey(const ValueKey('pick-day-8')), findsNothing);

    // Next week inside the month -> week 2.
    await tester.tap(find.text('Next week'));
    await tester.pumpAndSettle();
    expect(find.text('Tir 2019 · Week 2 · Days 8–14'), findsOneWidget);
    expect(find.byKey(const ValueKey('pick-day-8')), findsOneWidget);
    expect(find.byKey(const ValueKey('pick-day-14')), findsOneWidget);
    expect(find.byKey(const ValueKey('pick-day-15')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('pick-day-8')));
    await tester.pumpAndSettle();
    expect(picked, const EthiopianDate(2019, 5, 8));
  });

  testWidgets(
    'Pagume 2019 has one week of 6 days and Next week goes to the next year',
    (tester) async {
      EthiopianDate? picked;
      await openDatePicker(
        tester,
        const EthiopianDate(2019, 13, 1),
        (value) => picked = value,
      );

      await tester.tap(find.text('2019'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pagume'));
      await tester.pumpAndSettle();

      expect(find.text('Pagume 2019 · Week 1 · Days 1–6'), findsOneWidget);
      expect(find.text('Week 1'), findsOneWidget);
      expect(find.text('Week 2'), findsNothing);

      await tester.tap(find.text('Week 1'));
      await tester.pumpAndSettle();
      for (var day = 1; day <= 6; day++) {
        expect(find.byKey(ValueKey('pick-day-$day')), findsOneWidget);
      }
      expect(find.byKey(const ValueKey('pick-day-7')), findsNothing);

      await tester.tap(find.text('Next week'));
      await tester.pumpAndSettle();
      expect(find.text('Meskerem 2020 · Week 1 · Days 1–7'), findsOneWidget);
      expect(find.byKey(const ValueKey('pick-day-1')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('pick-day-1')));
      await tester.pumpAndSettle();
      expect(picked, const EthiopianDate(2020, 1, 1));
    },
  );

  testWidgets('Pagume 2020 has 5 days', (tester) async {
    await openDatePicker(tester, const EthiopianDate(2020, 13, 5), (_) {});

    await tester.tap(find.text('2020'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pagume'));
    await tester.pumpAndSettle();

    expect(find.text('Pagume 2020 · Week 1 · Days 1–5'), findsOneWidget);
    expect(find.text('Week 1'), findsOneWidget);
    expect(find.text('Week 2'), findsNothing);

    await tester.tap(find.text('Week 1'));
    await tester.pumpAndSettle();
    for (var day = 1; day <= 5; day++) {
      expect(find.byKey(ValueKey('pick-day-$day')), findsOneWidget);
    }
    expect(find.byKey(const ValueKey('pick-day-6')), findsNothing);
  });

  testWidgets(
    'month picker flows Year -> Month and returns an Ethiopian month',
    (tester) async {
      EthiopianMonth? picked;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async {
                    picked = await showEthiopianMonthPicker(
                      context,
                      initialMonth: const EthiopianMonth(2019, 4),
                    );
                  },
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('Choose year'), findsOneWidget);
      await tester.tap(find.text('2020'));
      await tester.pumpAndSettle();
      expect(find.text('Choose month · 2020'), findsOneWidget);

      await tester.tap(find.text('Pagume'));
      await tester.pumpAndSettle();
      expect(picked, const EthiopianMonth(2020, 13));
    },
  );
}
