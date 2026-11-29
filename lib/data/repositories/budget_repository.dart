import 'package:sqflite/sqflite.dart';

import '../../domain/models/budget.dart';
import '../../domain/models/category.dart';
import '../../domain/models/pay_period.dart';
import '../database/app_database.dart';
import '../database/db_constants.dart';
import 'category_repository.dart';
import 'transaction_repository.dart';

/// Persists overall and per-category budgets and computes period progress.
class BudgetRepository {
  BudgetRepository({
    required this._appDatabase,
    required this._transactionRepository,
    required this._categoryRepository,
  });

  final AppDatabase _appDatabase;
  final TransactionRepository _transactionRepository;
  final CategoryRepository _categoryRepository;

  Future<List<Budget>> getBudgets() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      DbTables.budgets,
      orderBy: 'CASE WHEN category_id IS NULL THEN 0 ELSE 1 END, id ASC',
    );
    return rows.map(_fromRow).toList();
  }

  Future<void> upsert(Budget budget) async {
    final db = await _appDatabase.database;
    // Enforce single overall budget (category_id IS NULL) cleanly since SQLite
    // allows multiple NULLs in a UNIQUE column.
    if (budget.categoryId == null) {
      await db.delete(
        DbTables.budgets,
        where: 'category_id IS NULL AND id != ?',
        whereArgs: <Object?>[budget.id],
      );
    }
    await db.insert(
      DbTables.budgets,
      _toRow(budget),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> delete(String id) async {
    final db = await _appDatabase.database;
    await db.delete(
      DbTables.budgets,
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<List<BudgetProgress>> getBudgetProgress(
    PayPeriod period, {
    DateTime? referenceDate,
  }) async {
    final budgets = await getBudgets();
    if (budgets.isEmpty) return const <BudgetProgress>[];

    final cashFlow = await _transactionRepository.getPeriodCashFlow(period);
    final categorySpend = await _transactionRepository.getExpenseByCategory(
      period,
    );
    final categories = await _categoryRepository.getCategories(
      type: CategoryType.expense,
      includeArchived: true,
    );
    final categoryMap = <String, Category>{for (final c in categories) c.id: c};

    final ref = referenceDate ?? DateTime.now();
    final remainingDays = period.daysRemainingFrom(ref);

    return budgets.map((budget) {
      final int spent = budget.isOverall
          ? cashFlow.expenseMinor
          : (categorySpend[budget.categoryId!] ?? 0);
      final remaining = budget.limitMinor - spent;
      final percentUsed = budget.limitMinor <= 0
          ? 0.0
          : (spent / budget.limitMinor) * 100.0;

      final BudgetStatus status;
      if (spent > budget.limitMinor) {
        status = BudgetStatus.exceeded;
      } else if (percentUsed >= budget.alertThresholdPercent) {
        status = BudgetStatus.warning;
      } else {
        status = BudgetStatus.ok;
      }

      final safePerDay = (remaining <= 0 || remainingDays <= 0)
          ? 0
          : (remaining / remainingDays).floor();

      return BudgetProgress(
        budget: budget,
        category: budget.categoryId == null
            ? null
            : categoryMap[budget.categoryId],
        spentMinor: spent,
        remainingMinor: remaining,
        percentUsed: percentUsed,
        dailySafeToSpendMinor: safePerDay,
        status: status,
      );
    }).toList();
  }

  Budget _fromRow(Map<String, Object?> row) {
    return Budget(
      id: row['id']! as String,
      categoryId: row['category_id'] as String?,
      limitMinor: (row['limit_minor']! as num).toInt(),
      alertThresholdPercent: (row['alert_threshold_percent']! as num).toInt(),
    );
  }

  Map<String, Object?> _toRow(Budget budget) {
    return <String, Object?>{
      'id': budget.id,
      'category_id': budget.categoryId,
      'limit_minor': budget.limitMinor,
      'alert_threshold_percent': budget.alertThresholdPercent,
    };
  }
}
