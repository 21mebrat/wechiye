import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:wechiye/core/db/app_database.dart';
import 'package:wechiye/features/sharing/data/settings_repository.dart';

void main() {
  sqfliteFfiInit();

  late Database db;
  late SqfliteSettingsRepository repo;

  setUp(() async {
    db = await openAppDatabaseAt(
      inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );
    repo = SqfliteSettingsRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('defaults to single mode', () async {
    expect(await repo.getMode(), AppMode.single);
  });

  test('saves and reads the shared mode', () async {
    await repo.setMode(AppMode.shared);
    expect(await repo.getMode(), AppMode.shared);
  });

  test('switching back to single overwrites the old value', () async {
    await repo.setMode(AppMode.shared);
    await repo.setMode(AppMode.single);
    expect(await repo.getMode(), AppMode.single);
  });
}
