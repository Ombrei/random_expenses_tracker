import 'package:sqflite/sqflite.dart';

import '../../domain/models/account.dart';
import '../database/app_database.dart';
import '../database/db_constants.dart';

/// Persists accounts and computes live SQL-backed balances.
class AccountRepository {
  AccountRepository({required this._appDatabase});

  final AppDatabase _appDatabase;

  Future<List<Account>> getAccounts({bool includeArchived = false}) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      DbTables.accounts,
      where: includeArchived ? null : 'is_archived = 0',
      orderBy: 'sort_order ASC, name ASC',
    );
    return rows.map(_fromRow).toList();
  }

  Future<List<AccountWithBalance>> getAccountsWithBalances({
    bool includeArchived = false,
  }) async {
    final db = await _appDatabase.database;
    final whereClause = includeArchived ? '' : 'WHERE a.is_archived = 0';
    final rows = await db.rawQuery('''
      SELECT
        a.*,
        a.initial_balance_minor
          + COALESCE((
              SELECT SUM(t.amount_minor)
              FROM ${DbTables.transactions} t
              WHERE t.account_id = a.id AND t.type = 'income'
            ), 0)
          - COALESCE((
              SELECT SUM(t.amount_minor)
              FROM ${DbTables.transactions} t
              WHERE t.account_id = a.id AND t.type = 'expense'
            ), 0)
          - COALESCE((
              SELECT SUM(t.amount_minor)
              FROM ${DbTables.transactions} t
              WHERE t.account_id = a.id AND t.type = 'transfer'
            ), 0)
          + COALESCE((
              SELECT SUM(t.amount_minor)
              FROM ${DbTables.transactions} t
              WHERE t.to_account_id = a.id AND t.type = 'transfer'
            ), 0) AS computed_balance_minor
      FROM ${DbTables.accounts} a
      $whereClause
      ORDER BY a.sort_order ASC, a.name ASC
    ''');

    return rows.map((row) {
      final account = _fromRow(row);
      final balance = (row['computed_balance_minor'] as num?)?.toInt() ?? 0;
      return AccountWithBalance(account: account, balanceMinor: balance);
    }).toList();
  }

  Future<Account?> getById(String id) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      DbTables.accounts,
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _fromRow(rows.first);
  }

  Future<void> upsert(Account account) async {
    final db = await _appDatabase.database;
    await db.insert(
      DbTables.accounts,
      _toRow(account),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> setArchived(String id, bool archived) async {
    final db = await _appDatabase.database;
    await db.update(
      DbTables.accounts,
      <String, Object?>{'is_archived': archived ? 1 : 0},
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<int> referenceCountForAccount(String id) async {
    final db = await _appDatabase.database;
    final txRows = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM ${DbTables.transactions} '
      'WHERE account_id = ? OR to_account_id = ?',
      <Object?>[id, id],
    );
    final recRows = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM ${DbTables.recurringRules} '
      'WHERE account_id = ? OR to_account_id = ?',
      <Object?>[id, id],
    );
    return ((txRows.first['cnt'] as num?)?.toInt() ?? 0) +
        ((recRows.first['cnt'] as num?)?.toInt() ?? 0);
  }

  /// Permanently deletes the wallet if it has no linked transactions or
  /// recurring rules; otherwise archives it so history stays intact.
  /// Returns `true` if permanently deleted, `false` if archived.
  Future<bool> removeAccount(String id) async {
    final db = await _appDatabase.database;
    final refs = await referenceCountForAccount(id);
    if (refs > 0) {
      await setArchived(id, true);
      return false;
    }
    await db.delete(
      DbTables.accounts,
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
    return true;
  }

  Account _fromRow(Map<String, Object?> row) {
    return Account(
      id: row['id']! as String,
      name: row['name']! as String,
      type: AccountType.fromStorageKey(row['type']! as String),
      initialBalanceMinor: (row['initial_balance_minor']! as num).toInt(),
      iconCode: (row['icon_code']! as num).toInt(),
      colorValue: (row['color_value']! as num).toInt(),
      brandKey: row['brand_key'] as String?,
      isArchived: (row['is_archived']! as num).toInt() == 1,
      sortOrder: (row['sort_order']! as num).toInt(),
    );
  }

  Map<String, Object?> _toRow(Account account) {
    return <String, Object?>{
      'id': account.id,
      'name': account.name,
      'type': account.type.storageKey,
      'initial_balance_minor': account.initialBalanceMinor,
      'icon_code': account.iconCode,
      'color_value': account.colorValue,
      'brand_key': account.brandKey,
      'is_archived': account.isArchived ? 1 : 0,
      'sort_order': account.sortOrder,
    };
  }
}
