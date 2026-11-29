import 'package:uuid/uuid.dart';

import '../../domain/models/finance_transaction.dart';
import '../../domain/models/recurring_rule.dart';
import '../../domain/services/pay_period_calculator.dart';
import '../database/app_database.dart';
import '../repositories/recurring_repository.dart';
import '../repositories/transaction_repository.dart';

/// Snapshot of a single rule's scheduling state before an auto-post batch,
/// used to restore the exact state if the user taps Undo.
class RuleScheduleSnapshot {
  const RuleScheduleSnapshot({
    required this.rule,
    required this.previousNextRunDate,
    required this.previousLastAutoPostedAt,
  });

  final RecurringRule rule;
  final DateTime previousNextRunDate;
  final DateTime? previousLastAutoPostedAt;
}

/// Summary returned by [RecurringEngine.processDueRules].
class AutoPostResult {
  const AutoPostResult({
    required this.batchId,
    required this.postedTransactions,
    required this.snapshots,
  });

  final String batchId;
  final List<FinanceTransaction> postedTransactions;
  final List<RuleScheduleSnapshot> snapshots;

  bool get hasPosted => postedTransactions.isNotEmpty;
}

/// Evaluates due recurring rules on startup, posts transactions atomically,
/// and supports one-tap atomic Undo.
class RecurringEngine {
  RecurringEngine({
    required this._appDatabase,
    required this._recurringRepository,
    required this._transactionRepository,
  });

  static const int maxCatchUpPerRule = 60;
  static const Uuid _uuid = Uuid();

  final AppDatabase _appDatabase;
  final RecurringRepository _recurringRepository;
  final TransactionRepository _transactionRepository;

  Future<AutoPostResult?> processDueRules(DateTime now) async {
    final today = PayPeriodCalculator.dateOnly(now);
    final activeRules = await _recurringRepository.getRules(activeOnly: true);
    final dueRules = activeRules.where((rule) {
      final nextDate = PayPeriodCalculator.dateOnly(rule.nextRunDate);
      return !nextDate.isAfter(today);
    }).toList();

    if (dueRules.isEmpty) return null;

    final batchId = 'batch_${_uuid.v4()}';
    final posted = <FinanceTransaction>[];
    final snapshots = <RuleScheduleSnapshot>[];

    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      for (final rule in dueRules) {
        snapshots.add(
          RuleScheduleSnapshot(
            rule: rule,
            previousNextRunDate: rule.nextRunDate,
            previousLastAutoPostedAt: rule.lastAutoPostedAt,
          ),
        );

        var cursor = PayPeriodCalculator.dateOnly(rule.nextRunDate);
        var count = 0;
        while (!cursor.isAfter(today) && count < maxCatchUpPerRule) {
          final noteText = rule.note.trim().isNotEmpty
              ? '${rule.title} • ${rule.note.trim()}'
              : rule.title;
          final tx = FinanceTransaction(
            id: 'tx_${_uuid.v4()}',
            type: rule.type,
            amountMinor: rule.amountMinor,
            accountId: rule.accountId,
            toAccountId: rule.toAccountId,
            categoryId: rule.type == TransactionType.transfer
                ? null
                : rule.categoryId,
            date: cursor,
            note: noteText,
            recurringRuleId: rule.id,
            autoPostBatchId: batchId,
            createdAt: now,
          );
          await _transactionRepository.upsertInTransaction(txn, tx);
          posted.add(tx);

          cursor = PayPeriodCalculator.nextOccurrenceForRule(rule, cursor);
          count++;
        }

        final updatedRule = rule.copyWith(
          nextRunDate: cursor,
          lastAutoPostedAt: now,
        );
        await _recurringRepository.upsertInTransaction(txn, updatedRule);
      }
    });

    if (posted.isEmpty) return null;
    return AutoPostResult(
      batchId: batchId,
      postedTransactions: posted,
      snapshots: snapshots,
    );
  }

  /// Manually posts a single occurrence of [rule] immediately and advances its
  /// next run date.
  Future<FinanceTransaction> postRuleNow(
    RecurringRule rule,
    DateTime now,
  ) async {
    final today = PayPeriodCalculator.dateOnly(now);
    final noteText = rule.note.trim().isNotEmpty
        ? '${rule.title} • ${rule.note.trim()}'
        : rule.title;
    final tx = FinanceTransaction(
      id: 'tx_${_uuid.v4()}',
      type: rule.type,
      amountMinor: rule.amountMinor,
      accountId: rule.accountId,
      toAccountId: rule.toAccountId,
      categoryId: rule.type == TransactionType.transfer
          ? null
          : rule.categoryId,
      date: today,
      note: noteText,
      recurringRuleId: rule.id,
      createdAt: now,
    );

    final nextRun = PayPeriodCalculator.nextOccurrenceForRule(rule, today);
    final updatedRule = rule.copyWith(
      nextRunDate: nextRun,
      lastAutoPostedAt: now,
    );

    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      await _transactionRepository.upsertInTransaction(txn, tx);
      await _recurringRepository.upsertInTransaction(txn, updatedRule);
    });

    return tx;
  }

  Future<void> undoAutoPost(AutoPostResult result) async {
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      await _transactionRepository.deleteByAutoPostBatch(txn, result.batchId);
      for (final snap in result.snapshots) {
        final restored = snap.rule.copyWith(
          nextRunDate: snap.previousNextRunDate,
          lastAutoPostedAt: snap.previousLastAutoPostedAt,
          clearLastAutoPostedAt: snap.previousLastAutoPostedAt == null,
        );
        await _recurringRepository.upsertInTransaction(txn, restored);
      }
    });
  }
}
