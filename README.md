# Wechiye

A Flutter (Android) app to track income and expenses in birr, for one person
or for two people who share costs and take turns paying for full months.

## Features

- Record income and expenses with day, amount and items/description.
- Money is stored as **integer cents** everywhere (1 birr = 100 cents), never
  as floating point. Input like `150.50` is parsed to `15050`.
- Monthly view with balance, income and expense totals for the selected month.
- Add, edit and delete transactions. Data is saved in a local SQLite database
  (sqflite).
- **Single mode:** track only your own money.
- **Shared mode:** each transaction records who paid (You / Friend). On the
  Sharing screen you pick a period of months; the app totals the expenses each
  person paid and shows who pays whom in cash.

### Sharing rule

Each person covers a full month in turn. Over the months being settled, the
person who paid more for expenses receives the difference from the other
person. Example: you spend 3,000 birr in your month and your friend spends
2,000 birr in the next month, so your friend pays you 1,000 birr cash.

Only expenses count. Income is personal and never part of the settlement.

## Project structure (feature-first)

```
lib/
  main.dart                     opens the database and starts the app
  app/app.dart                  MaterialApp, loads the controller
  core/
    db/app_database.dart        SQLite schema and open helpers
    money/money.dart            integer-cent formatting and parsing
    theme/app_theme.dart        light and dark themes
  features/
    transactions/
      data/money_transaction.dart      model (id, type, description, cents, date, paidBy)
      data/transaction_repository.dart repository contract + sqflite implementation
      logic/month.dart                 month math and date filters
      logic/summary.dart               income / expense / balance totals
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
Zustand store in React.

## Database

SQLite file `wechiye.db`, schema version 1:

- `transactions`: `id`, `type` (`income`/`expense`), `description`,
  `amount_cents` (> 0), `date` (ISO-8601 text), `paid_by` (`me`/`friend`).
- `settings`: `key`/`value`; stores `mode` = `single` or `shared`.

To change the schema later, increment the version in
`lib/core/db/app_database.dart` and add `onUpgrade`.

## Commands

```bash
flutter analyze          # static checks (must be clean)
flutter test             # unit, repository and widget tests
flutter run              # run on the connected Android device
flutter build apk --debug
```

## Dependencies

Added after checking pub.dev (current releases):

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
