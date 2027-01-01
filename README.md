# Wechiye

A Flutter (Android) app to track income and expenses in birr, for one person
or for two people who share costs and take turns paying for full months.

All dates are shown in the **Ethiopian calendar**. Gregorian dates are only
used internally for SQLite timestamps.

## Features

- **Ethiopian calendar only**: 13 months — Meskerem, Tikimt, Hidar, Tahsas,
  Tir, Yekatit, Megabit, Miazia, Ginbot, Sene, Hamle, Nehase (30 days each)
  and Pagume (5 days, 6 in a leap year).
- **Date picker by tapping**: Year → Month → Week → Day. The user never types
  a date and no Gregorian date picker is used.
  - Week 1 = days 1–7, Week 2 = 8–14, Week 3 = 15–21, Week 4 = 22–28,
    Week 5 = 29–30.
  - Pagume has one week only (5 or 6 days).
  - Each day shows its real weekday and number, e.g. `Monday 9`.
  - Only days that exist are listed. A week can start on any weekday.
  - The picker opens on the current date's month, week and day.
  - `Next week` moves to the next week, and from the last week of a month to
    week 1 of the next month (Pagume → next year's Meskerem).
- **Expenses** record:
  - item name (required),
  - quantity (more than 0, decimals allowed, e.g. `1.5`),
  - price of one in birr,
  - total = quantity × price of one, calculated automatically,
  - date (Ethiopian picker) and time (default now, changeable with a time
    picker).
  A day can have many items.
- **Income** needs only description, amount, date and time.
- **Totals**: day total, week total and month total are shown on the home
  screen, together with the month's income, expense and balance.
- Add, edit and delete transactions. Data is saved in a local SQLite database
  (sqflite). Editing a legacy version-1 expense treats it as quantity `1` at
  its total price.
- **Single mode**: track only your own money.
- **Shared mode**: each transaction records who paid (You / Friend). On the
  Sharing screen you pick a range of Ethiopian months; the app totals the
  expenses each person paid and shows who pays whom in cash.
- Money is stored as **integer cents** everywhere (1 birr = 100 cents), and
  quantities as integer thousandths (1.5 → 1500), so there is no floating
  point in storage or math.

### Ethiopian date conversion

- 1 Meskerem 2019 = 11 September 2026
- 23 Tahsas 2019 = 1 January 2027
- 1 Meskerem 2020 = 12 September 2027
- Leap years are years where `year % 4 == 3` (2019 is a leap year, so
  Pagume 2019 has 6 days).

### Sharing rule

Each person covers one full **Ethiopian month** in turn. Over the months being
settled, whoever paid more for expenses receives the difference in cash from
the other person. Example: you spend 3,000 birr in Meskerem and your friend
spends 2,000 birr in Tikimt, so your friend pays you 1,000 birr cash.

Only expenses count. Income is personal and never part of the settlement.

## Project structure (feature-first)

```
lib/
  main.dart                     opens the database and starts the app
  app/app.dart                  MaterialApp, loads the controller
  core/
    db/app_database.dart        SQLite schema (v2), migration and open helpers
    ethiopian_calendar/
      ethiopian_date.dart       conversion, months, leap years, weeks, formatting
      ethiopian_date_picker.dart Year -> Month -> Week -> Day picker + month picker
    money/money.dart            integer-cent and quantity math
    theme/app_theme.dart        light and dark themes
  features/
    transactions/
      data/money_transaction.dart      model (type, item/description, cents,
                                       date+time, paidBy, quantity, unit price)
      data/transaction_repository.dart contract + sqflite implementation
      logic/summary.dart               income / expense / balance totals
      logic/transaction_filters.dart   date range filters and expense sums
      presentation/screens/            home_screen.dart, transaction_form_screen.dart
      presentation/widgets/            summary_card.dart, transaction_tile.dart
      presentation/view_models/        transactions_controller.dart (ChangeNotifier)
    sharing/
      data/settings_repository.dart    single/shared mode stored in SQLite
      logic/settlement.dart            settlement and monthly breakdown
      presentation/screens/sharing_screen.dart
```

## State management

No extra package. One `TransactionsController extends ChangeNotifier` is
created in `main.dart` and passed to screens. Widgets use
`ListenableBuilder` to rebuild when it changes. This is similar to a small
Zustand store in React. The controller accepts an optional `clock` function
for tests.

## Database

SQLite file `wechiye.db`, schema version 2:

- `transactions`: `id`, `type` (`income`/`expense`), `description` (item name
  for expenses), `amount_cents` (> 0; computed total for expenses), `date`
  (ISO-8601 text with local date and time), `paid_by` (`me`/`friend`),
  `quantity_milli` (expense quantity × 1000), `unit_price_cents` (price of one).
- `settings`: `key`/`value`; stores `mode` = `single` or `shared`.

Version 1 databases upgrade automatically with `onUpgrade`: the two item
columns are added and old rows keep `NULL` item details.

To change the schema later, increment the version in
`lib/core/db/app_database.dart` and extend `onUpgrade`.

## Commands

```bash
flutter analyze          # static checks (must be clean)
flutter test             # unit, repository, picker and widget tests
flutter run              # run on the connected Android device
flutter build apk --debug
```

## Dependencies

Added after checking pub.dev:

- `sqflite` 2.4.8 — SQLite plugin used by the app.
- `path` 1.9.1 — joins database path segments.
- `sqflite_common_ffi` 2.4.8 (dev) — runs the same SQLite code in `flutter test`
  on the computer.

UI comes from `package:material_ui/material_ui.dart`.

## Development tip: wireless debugging

"Lost connection to device" after a few minutes is usually the phone screen
turning off and Android Doze suspending Wi-Fi. The app keeps running; only
the debug connection drops. Turn on Developer options -> "Stay awake" while
charging, raise the screen timeout, or use a USB cable.
