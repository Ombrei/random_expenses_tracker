import 'package:flutter_test/flutter_test.dart';
import 'package:random_expenses_tracker/data/database/app_database.dart';
import 'package:random_expenses_tracker/data/repositories/account_repository.dart';
import 'package:random_expenses_tracker/data/repositories/category_repository.dart';
import 'package:random_expenses_tracker/data/repositories/tag_repository.dart';
import 'package:random_expenses_tracker/data/services/csv_service.dart';
import 'package:random_expenses_tracker/domain/models/finance_transaction.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  late AppDatabase db;
  late AccountRepository accountRepo;
  late CategoryRepository categoryRepo;
  late TagRepository tagRepo;
  const csvService = CsvService();

  setUp(() {
    db = AppDatabase(
      databaseFactoryOverride: databaseFactoryFfi,
      databasePathOverride: inMemoryDatabasePath,
    );
    accountRepo = AccountRepository(appDatabase: db);
    categoryRepo = CategoryRepository(appDatabase: db);
    tagRepo = TagRepository(appDatabase: db);
  });

  tearDown(() async {
    await db.close();
  });

  test('exports and re-imports transactions cleanly', () async {
    final accounts = await accountRepo.getAccounts();
    final categories = await categoryRepo.getCategories();
    final tags = await tagRepo.getTags();

    final sample = <FinanceTransaction>[
      FinanceTransaction(
        id: 'tx_1',
        type: TransactionType.expense,
        amountMinor: 18550,
        accountId: 'acc_cash',
        categoryId: 'cat_food',
        date: DateTime(2026, 11, 29),
        note: 'Lunch at Jolly, Inc.',
        tagIds: const <String>['tag_essential'],
        createdAt: DateTime(2026, 11, 29),
      ),
      FinanceTransaction(
        id: 'tx_2',
        type: TransactionType.transfer,
        amountMinor: 200000,
        accountId: 'acc_bank',
        toAccountId: 'acc_ewallet',
        date: DateTime(2026, 11, 28),
        note: 'GCash top-up',
        createdAt: DateTime(2026, 11, 28),
      ),
    ];

    final csvString = csvService.exportTransactionsToCsv(
      transactions: sample,
      accounts: accounts,
      categories: categories,
      tags: tags,
    );

    final preview = csvService.parseCsvPreview(csvString);
    expect(preview.headers, <String>[
      'date',
      'type',
      'amount',
      'account',
      'to_account',
      'category',
      'tags',
      'note',
    ]);

    final imported = await csvService.buildTransactionsFromCsv(
      preview: preview,
      mapping: preview.suggestedMapping,
      defaultAccountId: 'acc_cash',
      existingAccounts: accounts,
      resolveCategory: (name, type) =>
          categoryRepo.findOrCreateByName(name: name, type: type),
      resolveTag: (name) => tagRepo.findOrCreateByName(name),
    );

    expect(imported.errors, isEmpty);
    expect(imported.transactions.length, 2);
    expect(imported.transactions[0].amountMinor, 18550);
    expect(imported.transactions[0].note, 'Lunch at Jolly, Inc.');
    expect(imported.transactions[1].type, TransactionType.transfer);
    expect(imported.transactions[1].toAccountId, 'acc_ewallet');
  });

  test('parses bank CSV with signed amounts and reports bad rows', () async {
    const rawBankCsv = '''
Posted Date,Description,Amount
2026-11-28,Payroll Credit,25000.00
2026-11-29,Coffee Shop,-150.75
not-a-date,Broken Row,-50.00
''';

    final accounts = await accountRepo.getAccounts();
    final preview = csvService.parseCsvPreview(rawBankCsv);
    final result = await csvService.buildTransactionsFromCsv(
      preview: preview,
      mapping: preview.suggestedMapping,
      defaultAccountId: 'acc_bank',
      existingAccounts: accounts,
      resolveCategory: (name, type) =>
          categoryRepo.findOrCreateByName(name: name, type: type),
      resolveTag: (name) => tagRepo.findOrCreateByName(name),
    );

    expect(result.transactions.length, 2);
    expect(result.transactions[0].type, TransactionType.income);
    expect(result.transactions[0].amountMinor, 2500000);
    expect(result.transactions[1].type, TransactionType.expense);
    expect(result.transactions[1].amountMinor, 15075);

    expect(result.errors.length, 1);
    expect(result.errors.first.rowNumber, 4);
  });
}
