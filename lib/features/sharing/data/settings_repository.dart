import 'package:sqflite/sqflite.dart';

/// Single: one person tracking their own money.
/// Shared: two people taking turns paying for full months.
enum AppMode { single, shared }

abstract interface class SettingsRepository {
  Future<AppMode> getMode();
  Future<void> setMode(AppMode mode);
}

class SqfliteSettingsRepository implements SettingsRepository {
  SqfliteSettingsRepository(this._db);

  final Database _db;

  static const _table = 'settings';
  static const _modeKey = 'mode';

  @override
  Future<AppMode> getMode() async {
    final rows = await _db.query(
      _table,
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [_modeKey],
      limit: 1,
    );
    if (rows.isEmpty) return AppMode.single;
    final value = rows.first['value'] as String?;
    for (final mode in AppMode.values) {
      if (mode.name == value) return mode;
    }
    return AppMode.single;
  }

  @override
  Future<void> setMode(AppMode mode) async {
    await _db.insert(_table, {
      'key': _modeKey,
      'value': mode.name,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
