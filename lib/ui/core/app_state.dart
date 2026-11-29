import 'package:flutter/foundation.dart' hide Category;

import '../../data/repositories/account_repository.dart';
import '../../data/repositories/bill_repository.dart';
import '../../data/repositories/budget_repository.dart';
import '../../data/repositories/category_repository.dart';
import '../../data/repositories/loan_repository.dart';
import '../../data/repositories/recurring_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../data/repositories/tag_repository.dart';
import '../../data/repositories/transaction_repository.dart';
import '../../data/services/csv_service.dart';
import '../../data/services/recurring_engine.dart';
import '../../domain/models/account.dart';
import '../../domain/models/app_settings.dart';
import '../../domain/models/bill.dart';
import '../../domain/models/budget.dart';
import '../../domain/models/category.dart';
import '../../domain/models/finance_transaction.dart';
import '../../domain/models/loan.dart';
import '../../domain/models/pay_period.dart';
import '../../domain/models/recurring_rule.dart';
import '../../domain/models/tag.dart';
import '../../domain/services/pay_period_calculator.dart';

/// Central application ViewModel holding shared reference data, active pay
/// period, recurring auto-post banner, and reactive mutation commands.
class AppState extends ChangeNotifier {
  AppState({
    required this.accountRepo,
    required this.categoryRepo,
    required this.tagRepo,
    required this.transactionRepo,
    required this.budgetRepo,
    required this.recurringRepo,
    required this.loanRepo,
    required this.billRepo,
    required this.settingsRepo,
    required this.recurringEngine,
    this.csvService = const CsvService(),
  });

  final AccountRepository accountRepo;
  final CategoryRepository categoryRepo;
  final TagRepository tagRepo;
  final TransactionRepository transactionRepo;
  final BudgetRepository budgetRepo;
  final RecurringRepository recurringRepo;
  final LoanRepository loanRepo;
  final BillRepository billRepo;
  final SettingsRepository settingsRepo;
  final RecurringEngine recurringEngine;
  final CsvService csvService;

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  AppSettings _settings = const AppSettings();
  AppSettings get settings => _settings;

  List<AccountWithBalance> _accounts = const <AccountWithBalance>[];
  List<AccountWithBalance> get accounts => _accounts;

  List<AccountWithBalance> _allAccounts = const <AccountWithBalance>[];
  List<AccountWithBalance> get allAccounts => _allAccounts;

  List<Category> _categories = const <Category>[];
  List<Category> get categories => _categories;

  List<Category> _allCategories = const <Category>[];
  List<Category> get allCategories => _allCategories;

  List<Tag> _tags = const <Tag>[];
  List<Tag> get tags => _tags;

  List<RecurringRule> _recurringRules = const <RecurringRule>[];
  List<RecurringRule> get recurringRules => _recurringRules;

  List<Loan> _loans = const <Loan>[];
  List<Loan> get loans => _loans;

  List<Loan> get activeLoans => _loans.where((l) => !l.isPaidOff).toList();

  List<Bill> _bills = const <Bill>[];
  List<Bill> get bills => _bills;

  List<Bill> get activeBills => _bills.where((b) => b.isActive).toList();

  int get totalRemainingDebtMinor =>
      activeLoans.fold<int>(0, (sum, loan) => sum + loan.remainingMinor);

  int get dueThisPeriodLoansMinor {
    final end = _selectedPeriod.exclusiveEnd;
    return activeLoans
        .where((l) => l.nextDueDate.isBefore(end))
        .fold<int>(0, (sum, l) => sum + l.installmentMinor);
  }

  int get dueThisPeriodBillsMinor {
    final end = _selectedPeriod.exclusiveEnd;
    return activeBills
        .where((b) => b.nextDueDate.isBefore(end))
        .fold<int>(0, (sum, b) => sum + b.amountMinor);
  }

  late PayPeriod _selectedPeriod = PayPeriodCalculator.currentPeriod(
    DateTime.now(),
    _settings,
  );
  PayPeriod get selectedPeriod => _selectedPeriod;

  PeriodCashFlow _periodCashFlow = const PeriodCashFlow(
    incomeMinor: 0,
    expenseMinor: 0,
  );
  PeriodCashFlow get periodCashFlow => _periodCashFlow;

  List<BudgetProgress> _budgetProgress = const <BudgetProgress>[];
  List<BudgetProgress> get budgetProgress => _budgetProgress;

  List<FinanceTransaction> _recentTransactions = const <FinanceTransaction>[];
  List<FinanceTransaction> get recentTransactions => _recentTransactions;

  AutoPostResult? _lastAutoPostBanner;
  AutoPostResult? get lastAutoPostBanner => _lastAutoPostBanner;

  int get totalNetWorthMinor =>
      _accounts.fold<int>(0, (sum, item) => sum + item.balanceMinor);

  int _dataRevision = 0;
  int get dataRevision => _dataRevision;

  Future<void> initialize({DateTime? nowOverride}) async {
    final now = nowOverride ?? DateTime.now();
    _settings = await settingsRepo.loadSettings();
    _selectedPeriod = PayPeriodCalculator.currentPeriod(now, _settings);

    final autoResult = await recurringEngine.processDueRules(now);
    _lastAutoPostBanner = (autoResult != null && autoResult.hasPosted)
        ? autoResult
        : null;

    await refreshAll(referenceDate: now);
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> refreshAll({DateTime? referenceDate}) async {
    final now = referenceDate ?? DateTime.now();
    _accounts = await accountRepo.getAccountsWithBalances();
    _allAccounts = await accountRepo.getAccountsWithBalances(
      includeArchived: true,
    );
    _categories = await categoryRepo.getCategories();
    _allCategories = await categoryRepo.getCategories(includeArchived: true);
    _tags = await tagRepo.getTags();
    _recurringRules = await recurringRepo.getRules();
    _loans = await loanRepo.getLoans();
    _bills = await billRepo.getBills();

    _periodCashFlow = await transactionRepo.getPeriodCashFlow(_selectedPeriod);
    _budgetProgress = await budgetRepo.getBudgetProgress(
      _selectedPeriod,
      referenceDate: now,
    );
    _recentTransactions = await transactionRepo.getTransactions(
      filter: TransactionFilter(
        startDate: _selectedPeriod.start,
        exclusiveEndDate: _selectedPeriod.exclusiveEnd,
        limit: 8,
      ),
    );
    _dataRevision++;
    notifyListeners();
  }

  Future<void> selectPreviousPeriod() async {
    _selectedPeriod = PayPeriodCalculator.previousPeriod(
      _selectedPeriod,
      _settings,
    );
    await refreshAll();
  }

  Future<void> selectNextPeriod() async {
    _selectedPeriod = PayPeriodCalculator.nextPeriod(
      _selectedPeriod,
      _settings,
    );
    await refreshAll();
  }

  Future<void> resetToCurrentPeriod() async {
    _selectedPeriod = PayPeriodCalculator.currentPeriod(
      DateTime.now(),
      _settings,
    );
    await refreshAll();
  }

  Future<void> updateSettings(AppSettings updated) async {
    _settings = updated;
    await settingsRepo.saveSettings(updated);
    _selectedPeriod = PayPeriodCalculator.currentPeriod(
      DateTime.now(),
      updated,
    );
    await refreshAll();
  }

  Future<void> saveTransaction(FinanceTransaction tx) async {
    await transactionRepo.upsert(tx);
    await refreshAll();
  }

  Future<void> deleteTransaction(String id) async {
    await transactionRepo.delete(id);
    await refreshAll();
  }

  Future<void> saveAccount(Account account) async {
    await accountRepo.upsert(account);
    await refreshAll();
  }

  Future<void> toggleArchiveAccount(Account account) async {
    await accountRepo.setArchived(account.id, !account.isArchived);
    await refreshAll();
  }

  Future<int> accountReferenceCount(String id) {
    return accountRepo.referenceCountForAccount(id);
  }

  /// Removes a wallet: deletes permanently if unused, or archives if linked
  /// to transactions/recurring rules. Returns `true` if deleted permanently.
  Future<bool> removeAccount(String id) async {
    final deleted = await accountRepo.removeAccount(id);
    await refreshAll();
    return deleted;
  }

  Future<void> saveCategory(Category category) async {
    await categoryRepo.upsert(category);
    await refreshAll();
  }

  Future<void> toggleArchiveCategory(Category category) async {
    await categoryRepo.setArchived(category.id, !category.isArchived);
    await refreshAll();
  }

  Future<Tag> createTag(String name, int colorValue) async {
    final tag = await tagRepo.findOrCreateByName(
      name,
      defaultColorValue: colorValue,
    );
    await refreshAll();
    return tag;
  }

  Future<void> deleteTag(String id) async {
    await tagRepo.delete(id);
    await refreshAll();
  }

  Future<void> saveBudget(Budget budget) async {
    await budgetRepo.upsert(budget);
    await refreshAll();
  }

  Future<void> deleteBudget(String id) async {
    await budgetRepo.delete(id);
    await refreshAll();
  }

  Future<void> saveRecurringRule(RecurringRule rule) async {
    await recurringRepo.upsert(rule);
    await refreshAll();
  }

  Future<void> toggleRecurringRule(RecurringRule rule) async {
    await recurringRepo.setActive(rule.id, !rule.isActive);
    await refreshAll();
  }

  Future<void> postRecurringRuleNow(RecurringRule rule) async {
    await recurringEngine.postRuleNow(rule, DateTime.now());
    await refreshAll();
  }

  Future<void> deleteRecurringRule(String id) async {
    await recurringRepo.delete(id);
    await refreshAll();
  }

  Future<void> saveLoan(Loan loan) async {
    await loanRepo.upsert(loan);
    await refreshAll();
  }

  Future<void> deleteLoan(String id) async {
    await loanRepo.delete(id);
    await refreshAll();
  }

  Future<List<LoanPayment>> getLoanPayments(String loanId) {
    return loanRepo.getPaymentsForLoan(loanId);
  }

  Future<void> recordLoanPayment({
    required Loan loan,
    required int amountMinor,
    required DateTime date,
    String? accountId,
    bool logAsExpense = true,
    String note = '',
  }) async {
    await loanRepo.recordPayment(
      loan: loan,
      amountMinor: amountMinor,
      date: date,
      accountId: accountId,
      logAsExpense: logAsExpense,
      note: note,
    );
    await refreshAll();
  }

  Future<void> saveBill(Bill bill) async {
    await billRepo.upsert(bill);
    await refreshAll();
  }

  Future<void> deleteBill(String id) async {
    await billRepo.delete(id);
    await refreshAll();
  }

  Future<void> markBillPaid({
    required Bill bill,
    required int paidAmountMinor,
    required DateTime date,
    String? accountId,
    bool logAsExpense = true,
    String note = '',
  }) async {
    await billRepo.markPaid(
      bill: bill,
      paidAmountMinor: paidAmountMinor,
      date: date,
      accountId: accountId,
      logAsExpense: logAsExpense,
      note: note,
    );
    await refreshAll();
  }

  Future<void> undoLastAutoPost() async {
    final banner = _lastAutoPostBanner;
    if (banner == null) return;
    await recurringEngine.undoAutoPost(banner);
    _lastAutoPostBanner = null;
    await refreshAll();
  }

  void dismissAutoPostBanner() {
    _lastAutoPostBanner = null;
    notifyListeners();
  }

  Account? accountById(String id) {
    for (final item in _allAccounts) {
      if (item.account.id == id) return item.account;
    }
    return null;
  }

  Category? categoryById(String? id) {
    if (id == null) return null;
    for (final cat in _allCategories) {
      if (cat.id == id) return cat;
    }
    return null;
  }

  Tag? tagById(String id) {
    for (final t in _tags) {
      if (t.id == id) return t;
    }
    return null;
  }
}
