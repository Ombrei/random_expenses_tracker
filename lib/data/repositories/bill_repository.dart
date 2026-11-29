import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/bill.dart';
import '../../domain/models/finance_transaction.dart';
import '../../domain/services/pay_period_calculator.dart';
import '../database/app_database.dart';
import '../database/db_constants.dart';
import 'transaction_repository.dart';

/// Persists tracked monthly bills and handles atomic "Mark Paid" actions.
class BillRepository {
  BillRepository({
    required this._appDatabase,
    required this._transactionRepository,
  });

  final AppDatabase _appDatabase;
  final TransactionRepository _transactionRepository;
  static const Uuid _uuid = Uuid();

  Future<List<Bill>> getBills() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      DbTables.bills,
      orderBy: 'is_active DESC, next_due_millis ASC, name ASC',
    );
    return rows.map(_fromRow).toList();
  }

  Future<void> upsert(Bill bill) async {
    final db = await _appDatabase.database;
    await db.insert(
      DbTables.bills,
      _toRow(bill),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> delete(String id) async {
    final db = await _appDatabase.database;
    await db.delete(DbTables.bills, where: 'id = ?', whereArgs: <Object?>[id]);
  }

  /// Marks [bill] paid for its current due cycle, advances [Bill.nextDueDate]
  /// by 1 month, and optionally logs an Expense under `Bills & Utilities`.
  Future<Bill> markPaid({
    required Bill bill,
    required int paidAmountMinor,
    required DateTime date,
    String? accountId,
    bool logAsExpense = true,
    String note = '',
  }) async {
    final db = await _appDatabase.database;
    final nextDue = PayPeriodCalculator.clampedMonthDate(
      bill.nextDueDate.year,
      bill.nextDueDate.month + 1,
      bill.dueDayOfMonth,
    );
    final updated = bill.copyWith(
      amountMinor: paidAmountMinor,
      nextDueDate: nextDue,
      lastPaidDate: date,
      lastPaidAmountMinor: paidAmountMinor,
    );

    await db.transaction((txn) async {
      if (logAsExpense && accountId != null) {
        final txNote = note.trim().isNotEmpty
            ? '${bill.name} • ${note.trim()}'
            : '${bill.name} bill';
        final tx = FinanceTransaction(
          id: 'tx_${_uuid.v4()}',
          type: TransactionType.expense,
          amountMinor: paidAmountMinor,
          accountId: accountId,
          categoryId: 'cat_bills',
          date: date,
          note: txNote,
          createdAt: DateTime.now(),
        );
        await _transactionRepository.upsertInTransaction(txn, tx);
      }

      await txn.insert(
        DbTables.bills,
        _toRow(updated),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });

    return updated;
  }

  Bill _fromRow(Map<String, Object?> row) {
    final lastPaidMillis = row['last_paid_millis'] as num?;
    return Bill(
      id: row['id']! as String,
      name: row['name']! as String,
      billerKey: row['biller_key'] as String?,
      category: BillCategory.fromStorageKey(row['category']! as String),
      amountMinor: (row['amount_minor']! as num).toInt(),
      dueDayOfMonth: (row['due_day_of_month']! as num).toInt(),
      nextDueDate: DateTime.fromMillisecondsSinceEpoch(
        (row['next_due_millis']! as num).toInt(),
      ),
      defaultAccountId: row['default_account_id'] as String?,
      note: (row['note'] as String?) ?? '',
      isActive: (row['is_active']! as num).toInt() == 1,
      lastPaidDate: lastPaidMillis == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(lastPaidMillis.toInt()),
      lastPaidAmountMinor: (row['last_paid_amount_minor'] as num?)?.toInt(),
    );
  }

  Map<String, Object?> _toRow(Bill bill) {
    return <String, Object?>{
      'id': bill.id,
      'name': bill.name,
      'biller_key': bill.billerKey,
      'category': bill.category.storageKey,
      'amount_minor': bill.amountMinor,
      'due_day_of_month': bill.dueDayOfMonth,
      'next_due_millis': bill.nextDueDate.millisecondsSinceEpoch,
      'default_account_id': bill.defaultAccountId,
      'note': bill.note,
      'is_active': bill.isActive ? 1 : 0,
      'last_paid_millis': bill.lastPaidDate?.millisecondsSinceEpoch,
      'last_paid_amount_minor': bill.lastPaidAmountMinor,
    };
  }
}
