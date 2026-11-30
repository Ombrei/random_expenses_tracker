import 'package:flutter_test/flutter_test.dart';
import 'package:random_expenses_tracker/data/database/app_database.dart';
import 'package:random_expenses_tracker/data/repositories/account_repository.dart';
import 'package:random_expenses_tracker/data/repositories/bill_repository.dart';
import 'package:random_expenses_tracker/data/repositories/loan_repository.dart';
import 'package:random_expenses_tracker/data/repositories/transaction_repository.dart';
import 'package:random_expenses_tracker/domain/models/bill.dart';
import 'package:random_expenses_tracker/domain/models/loan.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  late AppDatabase db;
  late AccountRepository accountRepo;
  late TransactionRepository transactionRepo;
  late LoanRepository loanRepo;
  late BillRepository billRepo;

  setUp(() {
    db = AppDatabase(
      databaseFactoryOverride: databaseFactoryFfi,
      databasePathOverride: inMemoryDatabasePath,
    );
    accountRepo = AccountRepository(appDatabase: db);
    transactionRepo = TransactionRepository(appDatabase: db);
    loanRepo = LoanRepository(
      appDatabase: db,
      transactionRepository: transactionRepo,
    );
    billRepo = BillRepository(
      appDatabase: db,
      transactionRepository: transactionRepo,
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('catalogs include major PH loans and household billers', () {
    final loanKeys = PhLoanCatalog.all.map((p) => p.key).toSet();
    expect(
      loanKeys,
      containsAll(<String>[
        'sloan',
        'spaylater',
        'gloan',
        'ggives',
        'gcredit',
        'maya_credit',
        'billease',
        'home_credit',
        'atome',
        'tala',
        'sss_loan',
        'pagibig_loan',
      ]),
    );

    final billerKeys = PhBillerCatalog.all.map((b) => b.key).toSet();
    expect(
      billerKeys,
      containsAll(<String>[
        'meralco',
        'maynilad',
        'manila_water',
        'pldt',
        'converge',
        'globe_home',
      ]),
    );
  });

  test(
    'records loan installment payments, updates wallet & marks paid off',
    () async {
      final loan = Loan(
        id: 'loan_sloan_1',
        name: 'SLoan - Laptop',
        providerKey: 'sloan',
        providerName: 'SLoan',
        loanType: LoanType.cashLoan,
        totalPayableMinor: 600000,
        paidMinor: 0,
        installmentMinor: 300000,
        totalInstallments: 2,
        paidInstallments: 0,
        dueDayOfMonth: 15,
        nextDueDate: DateTime(2026, 12, 15),
        defaultAccountId: 'acc_bank',
        createdAt: DateTime(2026, 11, 29),
      );
      await loanRepo.upsert(loan);

      // 1st payment
      final afterFirst = await loanRepo.recordPayment(
        loan: loan,
        amountMinor: 300000,
        date: DateTime(2026, 12, 14),
        accountId: 'acc_bank',
        logAsExpense: true,
      );
      expect(afterFirst.paidMinor, 300000);
      expect(afterFirst.remainingMinor, 300000);
      expect(afterFirst.paidInstallments, 1);
      expect(afterFirst.isPaidOff, isFalse);
      expect(afterFirst.nextDueDate, DateTime(2027, 1, 15));

      // Wallet balance deducted
      final balances = await accountRepo.getAccountsWithBalances();
      final bank = balances.firstWhere((a) => a.account.id == 'acc_bank');
      expect(bank.balanceMinor, -300000);

      // 2nd payment finishes the loan
      final afterSecond = await loanRepo.recordPayment(
        loan: afterFirst,
        amountMinor: 300000,
        date: DateTime(2027, 1, 14),
        accountId: 'acc_bank',
        logAsExpense: true,
      );
      expect(afterSecond.isPaidOff, isTrue);
      expect(afterSecond.remainingMinor, 0);

      final history = await loanRepo.getPaymentsForLoan(loan.id);
      expect(history.length, 2);
    },
  );

  test(
    'marks variable monthly bill paid, logs expense, advances due date',
    () async {
      final bill = Bill(
        id: 'bill_meralco',
        name: 'Meralco',
        billerKey: 'meralco',
        category: BillCategory.electricity,
        amountMinor: 320000,
        dueDayOfMonth: 20,
        nextDueDate: DateTime(2026, 12, 20),
        defaultAccountId: 'acc_ewallet',
      );
      await billRepo.upsert(bill);

      final updated = await billRepo.markPaid(
        bill: bill,
        paidAmountMinor: 345050,
        date: DateTime(2026, 12, 18),
        accountId: 'acc_ewallet',
        logAsExpense: true,
        note: 'Dec billing',
      );

      expect(updated.nextDueDate, DateTime(2027, 1, 20));
      expect(updated.lastPaidAmountMinor, 345050);

      final balances = await accountRepo.getAccountsWithBalances();
      final ewallet = balances.firstWhere((a) => a.account.id == 'acc_ewallet');
      expect(ewallet.balanceMinor, -345050);
    },
  );
}
