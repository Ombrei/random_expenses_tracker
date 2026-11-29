import 'package:sqflite/sqflite.dart';

import '../../domain/models/finance_transaction.dart';
import '../../domain/models/pay_period.dart';
import '../database/app_database.dart';
import '../database/db_constants.dart';

/// Filter options for querying transactions.
class TransactionFilter {
  const TransactionFilter({
    this.startDate,
    this.exclusiveEndDate,
    this.type,
    this.accountId,
    this.categoryId,
    this.tagId,
    this.searchQuery,
    this.limit,
  });

  final DateTime? startDate;
  final DateTime? exclusiveEndDate;
  final TransactionType? type;
  final String? accountId;
  final String? categoryId;
  final String? tagId;
  final String? searchQuery;
  final int? limit;
}

/// Aggregated cash-flow totals for a date range.
class PeriodCashFlow {
  const PeriodCashFlow({required this.incomeMinor, required this.expenseMinor});

  final int incomeMinor;
  final int expenseMinor;

  int get netMinor => incomeMinor - expenseMinor;
}

/// Persists transactions, transaction-tag relations, and period aggregations.
class TransactionRepository {
  TransactionRepository({required this._appDatabase});

  final AppDatabase _appDatabase;

  Future<List<FinanceTransaction>> getTransactions({
    TransactionFilter filter = const TransactionFilter(),
  }) async {
    final db = await _appDatabase.database;
    final whereParts = <String>[];
    final args = <Object?>[];

    if (filter.startDate != null) {
      whereParts.add('t.date_millis >= ?');
      args.add(filter.startDate!.millisecondsSinceEpoch);
    }
    if (filter.exclusiveEndDate != null) {
      whereParts.add('t.date_millis < ?');
      args.add(filter.exclusiveEndDate!.millisecondsSinceEpoch);
    }
    if (filter.type != null) {
      whereParts.add('t.type = ?');
      args.add(filter.type!.storageKey);
    }
    if (filter.accountId != null) {
      whereParts.add('(t.account_id = ? OR t.to_account_id = ?)');
      args.add(filter.accountId);
      args.add(filter.accountId);
    }
    if (filter.categoryId != null) {
      whereParts.add('t.category_id = ?');
      args.add(filter.categoryId);
    }
    if (filter.tagId != null) {
      whereParts.add(
        'EXISTS (SELECT 1 FROM ${DbTables.transactionTags} tt '
        'WHERE tt.transaction_id = t.id AND tt.tag_id = ?)',
      );
      args.add(filter.tagId);
    }
    if (filter.searchQuery != null && filter.searchQuery!.trim().isNotEmpty) {
      final like = '%${filter.searchQuery!.trim().toLowerCase()}%';
      whereParts.add(
        '(LOWER(t.note) LIKE ? OR EXISTS ('
        'SELECT 1 FROM ${DbTables.categories} c '
        'WHERE c.id = t.category_id AND LOWER(c.name) LIKE ?))',
      );
      args.add(like);
      args.add(like);
    }

    final whereSql = whereParts.isEmpty
        ? ''
        : 'WHERE ${whereParts.join(' AND ')}';
    final limitSql = filter.limit != null ? 'LIMIT ${filter.limit}' : '';

    final rows = await db.rawQuery('''
      SELECT t.*
      FROM ${DbTables.transactions} t
      $whereSql
      ORDER BY t.date_millis DESC, t.created_at_millis DESC
      $limitSql
    ''', args);

    if (rows.isEmpty) return const <FinanceTransaction>[];

    final txIds = rows.map((r) => r['id']! as String).toList();
    final tagsByTx = await _loadTagsForTransactions(db, txIds);

    return rows.map((row) {
      final id = row['id']! as String;
      return _fromRow(row, tagsByTx[id] ?? const <String>[]);
    }).toList();
  }

  Future<void> upsert(FinanceTransaction transaction) async {
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      await upsertInTransaction(txn, transaction);
    });
  }

  Future<void> upsertInTransaction(
    DatabaseExecutor txn,
    FinanceTransaction transaction,
  ) async {
    await txn.insert(
      DbTables.transactions,
      _toRow(transaction),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await txn.delete(
      DbTables.transactionTags,
      where: 'transaction_id = ?',
      whereArgs: <Object?>[transaction.id],
    );
    for (final tagId in transaction.tagIds.toSet()) {
      await txn.insert(DbTables.transactionTags, <String, Object?>{
        'transaction_id': transaction.id,
        'tag_id': tagId,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  Future<void> insertBatch(List<FinanceTransaction> transactions) async {
    if (transactions.isEmpty) return;
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      for (final tx in transactions) {
        await upsertInTransaction(txn, tx);
      }
    });
  }

  Future<void> delete(String id) async {
    final db = await _appDatabase.database;
    await db.delete(
      DbTables.transactions,
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<void> deleteByAutoPostBatch(
    DatabaseExecutor txn,
    String batchId,
  ) async {
    await txn.delete(
      DbTables.transactions,
      where: 'auto_post_batch_id = ?',
      whereArgs: <Object?>[batchId],
    );
  }

  Future<PeriodCashFlow> getPeriodCashFlow(PayPeriod period) async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(CASE WHEN type = 'income' THEN amount_minor ELSE 0 END), 0) AS total_income,
        COALESCE(SUM(CASE WHEN type = 'expense' THEN amount_minor ELSE 0 END), 0) AS total_expense
      FROM ${DbTables.transactions}
      WHERE date_millis >= ? AND date_millis < ?
      ''',
      <Object?>[
        period.start.millisecondsSinceEpoch,
        period.exclusiveEnd.millisecondsSinceEpoch,
      ],
    );
    final row = rows.first;
    return PeriodCashFlow(
      incomeMinor: (row['total_income'] as num?)?.toInt() ?? 0,
      expenseMinor: (row['total_expense'] as num?)?.toInt() ?? 0,
    );
  }

  /// Returns a map of `categoryId -> totalSpentMinor` for expenses in [period].
  Future<Map<String, int>> getExpenseByCategory(PayPeriod period) async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      '''
      SELECT category_id, COALESCE(SUM(amount_minor), 0) AS total_minor
      FROM ${DbTables.transactions}
      WHERE type = 'expense'
        AND category_id IS NOT NULL
        AND date_millis >= ?
        AND date_millis < ?
      GROUP BY category_id
      ORDER BY total_minor DESC
      ''',
      <Object?>[
        period.start.millisecondsSinceEpoch,
        period.exclusiveEnd.millisecondsSinceEpoch,
      ],
    );
    return <String, int>{
      for (final row in rows)
        row['category_id']! as String: (row['total_minor'] as num).toInt(),
    };
  }

  Future<Map<String, List<String>>> _loadTagsForTransactions(
    Database db,
    List<String> transactionIds,
  ) async {
    final result = <String, List<String>>{};
    const chunkSize = 200;
    for (var i = 0; i < transactionIds.length; i += chunkSize) {
      final chunk = transactionIds.sublist(
        i,
        i + chunkSize > transactionIds.length
            ? transactionIds.length
            : i + chunkSize,
      );
      final placeholders = List<String>.filled(chunk.length, '?').join(',');
      final rows = await db.rawQuery(
        'SELECT transaction_id, tag_id FROM ${DbTables.transactionTags} '
        'WHERE transaction_id IN ($placeholders)',
        chunk,
      );
      for (final row in rows) {
        final txId = row['transaction_id']! as String;
        final tagId = row['tag_id']! as String;
        result.putIfAbsent(txId, () => <String>[]).add(tagId);
      }
    }
    return result;
  }

  FinanceTransaction _fromRow(Map<String, Object?> row, List<String> tagIds) {
    return FinanceTransaction(
      id: row['id']! as String,
      type: TransactionType.fromStorageKey(row['type']! as String),
      amountMinor: (row['amount_minor']! as num).toInt(),
      accountId: row['account_id']! as String,
      toAccountId: row['to_account_id'] as String?,
      categoryId: row['category_id'] as String?,
      date: DateTime.fromMillisecondsSinceEpoch(
        (row['date_millis']! as num).toInt(),
      ),
      note: (row['note'] as String?) ?? '',
      tagIds: tagIds,
      recurringRuleId: row['recurring_rule_id'] as String?,
      autoPostBatchId: row['auto_post_batch_id'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (row['created_at_millis']! as num).toInt(),
      ),
    );
  }

  Map<String, Object?> _toRow(FinanceTransaction tx) {
    return <String, Object?>{
      'id': tx.id,
      'type': tx.type.storageKey,
      'amount_minor': tx.amountMinor,
      'account_id': tx.accountId,
      'to_account_id': tx.toAccountId,
      'category_id': tx.categoryId,
      'date_millis': tx.date.millisecondsSinceEpoch,
      'note': tx.note,
      'recurring_rule_id': tx.recurringRuleId,
      'auto_post_batch_id': tx.autoPostBatchId,
      'created_at_millis': tx.createdAt.millisecondsSinceEpoch,
    };
  }
}
