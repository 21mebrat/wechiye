import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

const _databaseName = 'wechiye.db';
const _databaseVersion = 2;

/// Opens the app database in the default Android app databases folder.
Future<Database> openAppDatabase() async {
  final path = p.join(await getDatabasesPath(), _databaseName);
  return openAppDatabaseAt(path);
}

/// Opens the app database at [path].
///
/// [factory] defaults to the global sqflite [databaseFactory] (set by the
/// Android plugin). Tests pass `databaseFactoryFfi` with an in-memory path.
Future<Database> openAppDatabaseAt(String path, {DatabaseFactory? factory}) {
  final dbFactory = factory ?? databaseFactory;
  return dbFactory.openDatabase(
    path,
    options: OpenDatabaseOptions(
      version: _databaseVersion,
      onCreate: (db, version) async {
        await db.execute('''
CREATE TABLE transactions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  type TEXT NOT NULL CHECK (type IN ('income', 'expense')),
  description TEXT NOT NULL,
  amount_cents INTEGER NOT NULL CHECK (amount_cents > 0),
  date TEXT NOT NULL,
  paid_by TEXT NOT NULL DEFAULT 'me' CHECK (paid_by IN ('me', 'friend')),
  quantity_milli INTEGER,
  unit_price_cents INTEGER
)''');
        await db.execute(
          'CREATE INDEX idx_transactions_date ON transactions(date)',
        );
        await db.execute('''
CREATE TABLE settings (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL
)''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          // Version 2 adds item quantities and price of one for expenses.
          // Existing v1 expenses keep null values (shown as legacy items).
          await db.execute(
            'ALTER TABLE transactions ADD COLUMN quantity_milli INTEGER',
          );
          await db.execute(
            'ALTER TABLE transactions ADD COLUMN unit_price_cents INTEGER',
          );
        }
      },
    ),
  );
}
