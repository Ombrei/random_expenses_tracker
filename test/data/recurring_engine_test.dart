import 'package:flutter_test/flutter_test.dart';
import 'package:random_expenses_tracker/data/database/app_database.dart';
import 'package:random_expenses_tracker/data/repositories/recurring_repository.dart';
import 'package:random_expenses_tracker/data/repositories/transaction_repository.dart';
import 'package:random_expenses_tracker/data/services/recurring_engine.dart';
import 'package:random_expenses_tracker/domain/models/finance_transaction.dart';
import 'package:random_expenses_tracker/domain/models/recurring_rule.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  late AppDatabase db;
  late RecurringRepository recurringRepo;
  late TransactionRepository transactionRepo;
  late RecurringEngine engine;

  setUp(() {
    db = AppDatabase(
      databaseFactoryOverride: databaseFactoryFfi,
      databasePathOverride: inMemoryDatabasePath,
    );
    recurringRepo = RecurringRepository(appDatabase: db);
    transactionRepo = TransactionRepository(appDatabase: db);
    engine = RecurringEngine(
      appDatabase: db,
      recurringRepository: recurringRepo,
      transactionRepository: transactionRepo,
    );
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'auto-posts due semi-monthly 13/28 rules and atomically undoes batch',
    () async {
      final originalNextRun = DateTime(2026, 11, 13);
      final rule = RecurringRule(
        id: 'rec_payday',
        title: 'Payday Salary',
        type: TransactionType.income,
        amountMinor: 2500000,
        accountId: 'acc_bpi',
        categoryId: 'cat_salary',
        frequency: RecurrenceFrequency.semiMonthly,
        dayOfMonth: 13,
        secondDayOfMonth: 28,
        nextRunDate: originalNextRun,
      );
      await recurringRepo.upsert(rule);

      // App opens on Nov 29 -> should post Nov 13 and Nov 28, advancing nextRun to Dec 13.
      final result = await engine.processDueRules(
        DateTime(2026, 11, 29, 9, 30),
      );
      expect(result, isNotNull);
      expect(result!.postedTransactions.length, 2);
      expect(result.postedTransactions[0].date, DateTime(2026, 11, 13));
      expect(result.postedTransactions[1].date, DateTime(2026, 11, 28));

      final updatedRules = await recurringRepo.getRules();
      expect(updatedRules.single.nextRunDate, DateTime(2026, 12, 13));

      final txsAfterPost = await transactionRepo.getTransactions();
      expect(txsAfterPost.length, 2);

      // Undo restores original nextRunDate and removes posted transactions
      await engine.undoAutoPost(result);
      final txsAfterUndo = await transactionRepo.getTransactions();
      expect(txsAfterUndo, isEmpty);

      final restoredRules = await recurringRepo.getRules();
      expect(restoredRules.single.nextRunDate, originalNextRun);
      expect(restoredRules.single.lastAutoPostedAt, isNull);
    },
  );
}
