import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'data/database/app_database.dart';
import 'data/repositories/account_repository.dart';
import 'data/repositories/bill_repository.dart';
import 'data/repositories/budget_repository.dart';
import 'data/repositories/category_repository.dart';
import 'data/repositories/loan_repository.dart';
import 'data/repositories/recurring_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/repositories/tag_repository.dart';
import 'data/repositories/transaction_repository.dart';
import 'data/services/recurring_engine.dart';
import 'ui/core/app_state.dart';
import 'ui/core/app_theme.dart';
import 'ui/features/shell/app_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(FinanceTrackerApp(appDatabase: AppDatabase()));
}

/// Root Material 3 application wiring SQLite repositories and [AppState].
class FinanceTrackerApp extends StatefulWidget {
  const FinanceTrackerApp({
    super.key,
    required this.appDatabase,
    this.nowOverride,
  });

  final AppDatabase appDatabase;
  final DateTime? nowOverride;

  @override
  State<FinanceTrackerApp> createState() => _FinanceTrackerAppState();
}

class _FinanceTrackerAppState extends State<FinanceTrackerApp> {
  late final AppState _appState;

  @override
  void initState() {
    super.initState();
    final accountRepo = AccountRepository(appDatabase: widget.appDatabase);
    final categoryRepo = CategoryRepository(appDatabase: widget.appDatabase);
    final tagRepo = TagRepository(appDatabase: widget.appDatabase);
    final transactionRepo = TransactionRepository(
      appDatabase: widget.appDatabase,
    );
    final budgetRepo = BudgetRepository(
      appDatabase: widget.appDatabase,
      transactionRepository: transactionRepo,
      categoryRepository: categoryRepo,
    );
    final recurringRepo = RecurringRepository(appDatabase: widget.appDatabase);
    final loanRepo = LoanRepository(
      appDatabase: widget.appDatabase,
      transactionRepository: transactionRepo,
    );
    final billRepo = BillRepository(
      appDatabase: widget.appDatabase,
      transactionRepository: transactionRepo,
    );
    final settingsRepo = SettingsRepository(appDatabase: widget.appDatabase);
    final recurringEngine = RecurringEngine(
      appDatabase: widget.appDatabase,
      recurringRepository: recurringRepo,
      transactionRepository: transactionRepo,
    );

    _appState = AppState(
      accountRepo: accountRepo,
      categoryRepo: categoryRepo,
      tagRepo: tagRepo,
      transactionRepo: transactionRepo,
      budgetRepo: budgetRepo,
      recurringRepo: recurringRepo,
      loanRepo: loanRepo,
      billRepo: billRepo,
      settingsRepo: settingsRepo,
      recurringEngine: recurringEngine,
    )..initialize(nowOverride: widget.nowOverride);
  }

  @override
  void dispose() {
    _appState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AppState>.value(
      value: _appState,
      child: Consumer<AppState>(
        builder: (context, appState, _) {
          return MaterialApp(
            title: 'Finance Tracker',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: appState.settings.themeMode,
            home: const AppShell(),
          );
        },
      ),
    );
  }
}
