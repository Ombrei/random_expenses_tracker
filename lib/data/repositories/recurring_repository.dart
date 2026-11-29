import 'package:sqflite/sqflite.dart';

import '../../domain/models/finance_transaction.dart';
import '../../domain/models/recurring_rule.dart';
import '../database/app_database.dart';
import '../database/db_constants.dart';

/// Persists recurring transaction and subscription rules.
class RecurringRepository {
  RecurringRepository({required this._appDatabase});

  final AppDatabase _appDatabase;

  Future<List<RecurringRule>> getRules({bool activeOnly = false}) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      DbTables.recurringRules,
      where: activeOnly ? 'is_active = 1' : null,
      orderBy: 'is_active DESC, next_run_millis ASC, title ASC',
    );
    return rows.map(_fromRow).toList();
  }

  Future<void> upsert(RecurringRule rule) async {
    final db = await _appDatabase.database;
    await upsertInTransaction(db, rule);
  }

  Future<void> upsertInTransaction(
    DatabaseExecutor txn,
    RecurringRule rule,
  ) async {
    await txn.insert(
      DbTables.recurringRules,
      _toRow(rule),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> setActive(String id, bool isActive) async {
    final db = await _appDatabase.database;
    await db.update(
      DbTables.recurringRules,
      <String, Object?>{'is_active': isActive ? 1 : 0},
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<void> delete(String id) async {
    final db = await _appDatabase.database;
    await db.delete(
      DbTables.recurringRules,
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  RecurringRule _fromRow(Map<String, Object?> row) {
    final lastMillis = row['last_auto_posted_millis'] as num?;
    return RecurringRule(
      id: row['id']! as String,
      title: row['title']! as String,
      type: TransactionType.fromStorageKey(row['type']! as String),
      amountMinor: (row['amount_minor']! as num).toInt(),
      accountId: row['account_id']! as String,
      toAccountId: row['to_account_id'] as String?,
      categoryId: row['category_id'] as String?,
      frequency: RecurrenceFrequency.fromStorageKey(
        row['frequency']! as String,
      ),
      dayOfMonth: (row['day_of_month']! as num).toInt(),
      secondDayOfMonth: (row['second_day_of_month'] as num?)?.toInt(),
      nextRunDate: DateTime.fromMillisecondsSinceEpoch(
        (row['next_run_millis']! as num).toInt(),
      ),
      isActive: (row['is_active']! as num).toInt() == 1,
      lastAutoPostedAt: lastMillis == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(lastMillis.toInt()),
      note: (row['note'] as String?) ?? '',
    );
  }

  Map<String, Object?> _toRow(RecurringRule rule) {
    return <String, Object?>{
      'id': rule.id,
      'title': rule.title,
      'type': rule.type.storageKey,
      'amount_minor': rule.amountMinor,
      'account_id': rule.accountId,
      'to_account_id': rule.toAccountId,
      'category_id': rule.categoryId,
      'frequency': rule.frequency.storageKey,
      'day_of_month': rule.dayOfMonth,
      'second_day_of_month': rule.secondDayOfMonth,
      'next_run_millis': rule.nextRunDate.millisecondsSinceEpoch,
      'is_active': rule.isActive ? 1 : 0,
      'last_auto_posted_millis': rule.lastAutoPostedAt?.millisecondsSinceEpoch,
      'note': rule.note,
    };
  }
}
