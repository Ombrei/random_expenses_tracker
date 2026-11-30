import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import '../../domain/models/app_settings.dart';
import '../database/app_database.dart';
import '../database/db_constants.dart';

/// Persists key-value [AppSettings] in SQLite.
class SettingsRepository {
  SettingsRepository({required this._appDatabase});

  final AppDatabase _appDatabase;

  Future<AppSettings> loadSettings() async {
    final db = await _appDatabase.database;
    final rows = await db.query(DbTables.appSettings);
    final map = <String, String>{
      for (final row in rows) row['key']! as String: row['value']! as String,
    };

    return AppSettings(
      currencyCode: map[DbSettingsKeys.currencyCode] ?? 'PHP',
      currencySymbol: map[DbSettingsKeys.currencySymbol] ?? '₱',
      themeMode: _parseThemeMode(map[DbSettingsKeys.themeMode]),
      cycleType: BudgetCycleType.fromStorageKey(
        map[DbSettingsKeys.cycleType] ?? 'semi_monthly',
      ),
      payday1: int.tryParse(map[DbSettingsKeys.payday1] ?? '') ?? 15,
      payday2: int.tryParse(map[DbSettingsKeys.payday2] ?? '') ?? 30,
      monthStartDay: int.tryParse(map[DbSettingsKeys.monthStartDay] ?? '') ?? 1,
    );
  }

  Future<void> saveSettings(AppSettings settings) async {
    final db = await _appDatabase.database;
    final pairs = <String, String>{
      DbSettingsKeys.currencyCode: settings.currencyCode,
      DbSettingsKeys.currencySymbol: settings.currencySymbol,
      DbSettingsKeys.themeMode: _themeModeToString(settings.themeMode),
      DbSettingsKeys.cycleType: settings.cycleType.storageKey,
      DbSettingsKeys.payday1: settings.payday1.toString(),
      DbSettingsKeys.payday2: settings.payday2.toString(),
      DbSettingsKeys.monthStartDay: settings.monthStartDay.toString(),
    };

    final batch = db.batch();
    pairs.forEach((key, value) {
      batch.insert(DbTables.appSettings, <String, Object?>{
        'key': key,
        'value': value,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
    await batch.commit(noResult: true);
  }

  ThemeMode _parseThemeMode(String? raw) {
    switch (raw) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  String _themeModeToString(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }
}
