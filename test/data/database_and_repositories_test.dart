import 'package:flutter_test/flutter_test.dart';
import 'package:random_expenses_tracker/data/database/app_database.dart';
import 'package:random_expenses_tracker/data/repositories/account_repository.dart';
import 'package:random_expenses_tracker/data/repositories/budget_repository.dart';
import 'package:random_expenses_tracker/data/repositories/category_repository.dart';
import 'package:random_expenses_tracker/data/repositories/settings_repository.dart';
import 'package:random_expenses_tracker/data/repositories/tag_repository.dart';
import 'package:random_expenses_tracker/data/repositories/transaction_repository.dart';
import 'package:random_expenses_tracker/domain/models/account.dart';
import 'package:random_expenses_tracker/domain/models/app_settings.dart';
import 'package:random_expenses_tracker/domain/models/budget.dart';
import 'package:random_expenses_tracker/domain/models/finance_transaction.dart';
import 'package:random_expenses_tracker/domain/models/pay_period.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  late AppDatabase db;
  late AccountRepository accountRepo;
  late CategoryRepository categoryRepo;
  late TagRepository tagRepo;
  late TransactionRepository transactionRepo;
  late BudgetRepository budgetRepo;
  late SettingsRepository settingsRepo;

  setUp(() {
    db = AppDatabase(
      databaseFactoryOverride: databaseFactoryFfi,
      databasePathOverride: inMemoryDatabasePath,
    );
    accountRepo = AccountRepository(appDatabase: db);
    categoryRepo = CategoryRepository(appDatabase: db);
    tagRepo = TagRepository(appDatabase: db);
    transactionRepo = TransactionRepository(appDatabase: db);
    budgetRepo = BudgetRepository(
      appDatabase: db,
      transactionRepository: transactionRepo,
      categoryRepository: categoryRepo,
    );
    settingsRepo = SettingsRepository(appDatabase: db);
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'seeds PHP settings, semi-monthly 15/30 cycle, generic accounts, categories, tags',
    () async {
      final settings = await settingsRepo.loadSettings();
      expect(settings.currencyCode, 'PHP');
      expect(settings.currencySymbol, '₱');
      expect(settings.cycleType, BudgetCycleType.semiMonthly);
      expect(settings.payday1, 15);
      expect(settings.payday2, 30);

      final accounts = await accountRepo.getAccounts();
      expect(accounts.length, 4);
      final accountNames = accounts.map((a) => a.name).toSet();
      expect(
        accountNames,
        containsAll(<String>['Cash', 'Bank Account', 'E-Wallet', 'Credit Card']),
      );
      expect(accounts.every((a) => a.brandKey == null), isTrue);

      final categories = await categoryRepo.getCategories();
      final categoryNames = categories.map((c) => c.name).toSet();
      expect(
        categoryNames,
        containsAll(<String>[
          'Food & Dining',
          'Groceries',
          'Transport',
          'Bills & Utilities',
          'Housing & Rent',
          'Shopping',
          'Entertainment',
          'Health',
          'Personal Care',
          'Subscriptions',
          'Loans & Debt',
          'Misc',
        ]),
      );
      expect(
        categoryNames.any((name) => name.toLowerCase().startsWith('allowance')),
        isFalse,
      );

      final tags = await tagRepo.getTags();
      expect(tags.length, greaterThanOrEqualTo(3));
    },
  );

  test(
    'computes account balances across income, expense, transfer, and delete',
    () async {
      final now = DateTime(2026, 11, 29, 10);

      // Income ₱30,000 into Bank Account
      await transactionRepo.upsert(
        FinanceTransaction(
          id: 'tx_1',
          type: TransactionType.income,
          amountMinor: 3000000,
          accountId: 'acc_bank',
          categoryId: 'cat_salary',
          date: now,
          tagIds: const <String>['tag_work'],
          createdAt: now,
        ),
      );

      // Transfer ₱5,000 from Bank Account to cash
      await transactionRepo.upsert(
        FinanceTransaction(
          id: 'tx_2',
          type: TransactionType.transfer,
          amountMinor: 500000,
          accountId: 'acc_bank',
          toAccountId: 'acc_cash',
          date: now,
          createdAt: now,
        ),
      );

      // Expense ₱250.50 from cash
      await transactionRepo.upsert(
        FinanceTransaction(
          id: 'tx_3',
          type: TransactionType.expense,
          amountMinor: 25050,
          accountId: 'acc_cash',
          categoryId: 'cat_food',
          date: now,
          tagIds: const <String>['tag_essential'],
          createdAt: now,
        ),
      );

      var balances = await accountRepo.getAccountsWithBalances();
      final bank = balances.firstWhere((b) => b.account.id == 'acc_bank');
      final cash = balances.firstWhere((b) => b.account.id == 'acc_cash');

      expect(bank.balanceMinor, 2500000);
      expect(cash.balanceMinor, 474950);

      // Delete transfer -> Bank Account returns to 3000000, cash drops to -25050
      await transactionRepo.delete('tx_2');
      balances = await accountRepo.getAccountsWithBalances();
      expect(
        balances.firstWhere((b) => b.account.id == 'acc_bank').balanceMinor,
        3000000,
      );
      expect(
        balances.firstWhere((b) => b.account.id == 'acc_cash').balanceMinor,
        -25050,
      );
    },
  );

  test(
    'adds new PH bank wallet and deletes unused or archives referenced wallet',
    () async {
      const bdo = Account(
        id: 'acc_bdo_custom',
        name: 'BDO Savings',
        type: AccountType.bank,
        initialBalanceMinor: 100000,
        iconCode: 1,
        colorValue: 0xFF0038A8,
        brandKey: 'bdo',
      );
      await accountRepo.upsert(bdo);
      final fetched = await accountRepo.getById('acc_bdo_custom');
      expect(fetched, isNotNull);
      expect(fetched!.brandKey, 'bdo');

      // Unused wallet is permanently deleted
      final wasDeleted = await accountRepo.removeAccount('acc_bdo_custom');
      expect(wasDeleted, isTrue);
      expect(await accountRepo.getById('acc_bdo_custom'), isNull);

      // Wallet with transactions is archived rather than deleted
      await transactionRepo.upsert(
        FinanceTransaction(
          id: 'tx_ewallet',
          type: TransactionType.expense,
          amountMinor: 15000,
          accountId: 'acc_ewallet',
          categoryId: 'cat_food',
          date: DateTime(2026, 11, 29),
          createdAt: DateTime(2026, 11, 29),
        ),
      );
      final ewalletDeleted = await accountRepo.removeAccount('acc_ewallet');
      expect(ewalletDeleted, isFalse);
      final ewalletAfter = await accountRepo.getById('acc_ewallet');
      expect(ewalletAfter, isNotNull);
      expect(ewalletAfter!.isArchived, isTrue);
    },
  );

  test(
    'computes overall and category budget progress and daily safe-to-spend',
    () async {
      final period = PayPeriod(
        start: DateTime(2026, 11, 28),
        end: DateTime(2026, 12, 12),
      );

      await budgetRepo.upsert(
        const Budget(id: 'b_overall', categoryId: null, limitMinor: 1500000),
      );
      await budgetRepo.upsert(
        const Budget(
          id: 'b_food',
          categoryId: 'cat_food',
          limitMinor: 100000,
          alertThresholdPercent: 80,
        ),
      );

      await transactionRepo.upsert(
        FinanceTransaction(
          id: 'tx_food_1',
          type: TransactionType.expense,
          amountMinor: 85000,
          accountId: 'acc_cash',
          categoryId: 'cat_food',
          date: DateTime(2026, 11, 29),
          createdAt: DateTime(2026, 11, 29),
        ),
      );

      final progress = await budgetRepo.getBudgetProgress(
        period,
        referenceDate: DateTime(2026, 12, 8),
      );

      final overall = progress.firstWhere((p) => p.budget.isOverall);
      final food = progress.firstWhere(
        (p) => p.budget.categoryId == 'cat_food',
      );

      expect(overall.spentMinor, 85000);
      expect(overall.remainingMinor, 1415000);
      // 5 days remaining (Dec 8..Dec 12 inclusive)
      expect(overall.dailySafeToSpendMinor, 283000);
      expect(overall.status, BudgetStatus.ok);

      expect(food.spentMinor, 85000);
      expect(food.percentUsed, closeTo(85.0, 0.01));
      expect(food.status, BudgetStatus.warning);
    },
  );

  test(
    'upgrades v1 database to v4: adds brand_key, loans/bills tables, and Loans & Debt category without removing user categories',
    () async {
      final tempPath =
          '${await databaseFactoryFfi.getDatabasesPath()}/test_upgrade_v1_v4_${DateTime.now().microsecondsSinceEpoch}.db';
      addTearDown(() async {
        await databaseFactoryFfi.deleteDatabase(tempPath);
      });

      final v1 = await databaseFactoryFfi.openDatabase(
        tempPath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (rawDb, version) async {
            await rawDb.execute(
              'CREATE TABLE accounts (id TEXT PRIMARY KEY, name TEXT NOT NULL, type TEXT NOT NULL, initial_balance_minor INTEGER NOT NULL DEFAULT 0, icon_code INTEGER NOT NULL, color_value INTEGER NOT NULL, is_archived INTEGER NOT NULL DEFAULT 0, sort_order INTEGER NOT NULL DEFAULT 0)',
            );
            await rawDb.execute(
              'CREATE TABLE categories (id TEXT PRIMARY KEY, name TEXT NOT NULL, type TEXT NOT NULL, icon_code INTEGER NOT NULL, color_value INTEGER NOT NULL, is_archived INTEGER NOT NULL DEFAULT 0, sort_order INTEGER NOT NULL DEFAULT 0)',
            );
            await rawDb.insert('accounts', <String, Object?>{
              'id': 'acc_cash',
              'name': 'Cash',
              'type': 'cash',
              'initial_balance_minor': 0,
              'icon_code': 1,
              'color_value': 0xFF2E7D32,
              'is_archived': 0,
              'sort_order': 0,
            });
            await rawDb.insert('categories', <String, Object?>{
              'id': 'cat_transport',
              'name': 'Transport',
              'type': 'expense',
              'icon_code': 1,
              'color_value': 0xFF1565C0,
              'is_archived': 0,
              'sort_order': 0,
            });
          },
        ),
      );
      await v1.close();

      final upgradedDb = AppDatabase(
        databaseFactoryOverride: databaseFactoryFfi,
        databasePathOverride: tempPath,
      );
      addTearDown(() async => upgradedDb.close());
      final upgradedCatRepo = CategoryRepository(appDatabase: upgradedDb);
      final upgradedAccRepo = AccountRepository(appDatabase: upgradedDb);

      final accounts = await upgradedAccRepo.getAccounts();
      expect(accounts.single.id, 'acc_cash');
      expect(accounts.single.brandKey, isNull);

      final activeCats = await upgradedCatRepo.getCategories();
      final activeIds = activeCats.map((c) => c.id).toSet();
      expect(activeIds, containsAll(<String>['cat_transport', 'cat_loans']));
    },
  );
}
