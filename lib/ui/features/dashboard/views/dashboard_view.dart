import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../domain/models/budget.dart';
import '../../../core/app_state.dart';
import '../../../core/app_theme.dart';
import '../../../core/currency_formatter.dart';
import '../../../core/widgets/account_avatar.dart';
import '../../../core/widgets/budget_progress_card.dart';
import '../../../core/widgets/period_selector_bar.dart';
import '../../../core/widgets/transaction_tile.dart';
import '../../accounts/views/accounts_view.dart';
import '../../loans_bills/views/loans_bills_view.dart';
import '../../summary/views/payday_summary_view.dart';
import '../../transactions/views/transaction_form_sheet.dart';

/// Home dashboard highlighting payday cycle cash flow, account balances,
/// recurring auto-post alerts, top budgets, and recent transactions.
class DashboardView extends StatelessWidget {
  const DashboardView({
    super.key,
    required this.onOpenTransactionsTab,
    required this.onOpenBudgetsTab,
  });

  final VoidCallback onOpenTransactionsTab;
  final VoidCallback onOpenBudgetsTab;

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final theme = Theme.of(context);
    final colors = theme.extension<FinanceColors>() ?? FinanceColors.light;
    final symbol = appState.settings.currencySymbol;
    final period = appState.selectedPeriod;
    final cashFlow = appState.periodCashFlow;
    final autoBanner = appState.lastAutoPostBanner;

    BudgetProgress? overallBudget;
    for (final item in appState.budgetProgress) {
      if (item.budget.isOverall) {
        overallBudget = item;
        break;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Finance Tracker'),
        actions: <Widget>[
          IconButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const PaydaySummaryView(),
              ),
            ),
            icon: const Icon(Icons.summarize_outlined),
            tooltip: 'Payday Summary',
          ),
          IconButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const AccountsView()),
            ),
            icon: const Icon(Icons.account_balance_wallet_outlined),
            tooltip: 'Accounts & Wallets',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: appState.refreshAll,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
          children: <Widget>[
            if (autoBanner != null && autoBanner.hasPosted) ...<Widget>[
              Card(
                color: theme.colorScheme.secondaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.autorenew_rounded,
                        color: theme.colorScheme.onSecondaryContainer,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Auto-posted ${autoBanner.postedTransactions.length} '
                          'recurring ${autoBanner.postedTransactions.length == 1 ? 'item' : 'items'}.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSecondaryContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: appState.undoLastAutoPost,
                        child: const Text('Undo'),
                      ),
                      IconButton(
                        onPressed: appState.dismissAutoPostBanner,
                        icon: const Icon(Icons.close, size: 18),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            PeriodSelectorBar(
              period: period,
              onPrevious: appState.selectPreviousPeriod,
              onNext: appState.selectNextPeriod,
              onTapToday: appState.resetToCurrentPeriod,
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: <Color>[
                    theme.colorScheme.primaryContainer,
                    theme.colorScheme.surfaceContainerHigh,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Total Balance (${appState.accounts.length} wallets)',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer.withValues(
                        alpha: 0.8,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    CurrencyFormatter.format(
                      appState.totalNetWorthMinor,
                      symbol: symbol,
                    ),
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _CashFlowStat(
                          label: 'Income',
                          amountText: CurrencyFormatter.format(
                            cashFlow.incomeMinor,
                            symbol: symbol,
                          ),
                          color: colors.income,
                        ),
                      ),
                      Expanded(
                        child: _CashFlowStat(
                          label: 'Expenses',
                          amountText: CurrencyFormatter.format(
                            cashFlow.expenseMinor,
                            symbol: symbol,
                          ),
                          color: colors.expense,
                        ),
                      ),
                      Expanded(
                        child: _CashFlowStat(
                          label: 'Net',
                          amountText: CurrencyFormatter.format(
                            cashFlow.netMinor,
                            symbol: symbol,
                            showSign: true,
                          ),
                          color: cashFlow.netMinor >= 0
                              ? colors.income
                              : colors.expense,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonalIcon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const PaydaySummaryView(),
                        ),
                      ),
                      icon: const Icon(Icons.summarize_outlined, size: 18),
                      label: const Text('Payday Expense Summary'),
                    ),
                  ),
                  if (overallBudget != null) ...<Widget>[
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          overallBudget.remainingMinor >= 0
                              ? 'Daily safe-to-spend'
                              : 'Overall budget exceeded',
                          style: theme.textTheme.labelMedium,
                        ),
                        Text(
                          overallBudget.remainingMinor >= 0
                              ? '${CurrencyFormatter.format(overallBudget.dailySafeToSpendMinor, symbol: symbol)}/day'
                              : CurrencyFormatter.format(
                                  overallBudget.remainingMinor.abs(),
                                  symbol: symbol,
                                ),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: overallBudget.remainingMinor >= 0
                                ? theme.colorScheme.primary
                                : colors.exceeded,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              const LoansBillsView(initialTabIndex: 0),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Icon(
                                  Icons.request_quote_outlined,
                                  size: 18,
                                  color: theme.colorScheme.primary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Loans',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              appState.activeLoans.isEmpty
                                  ? 'Track loans'
                                  : CurrencyFormatter.format(
                                      appState.totalRemainingDebtMinor,
                                      symbol: symbol,
                                      compactWhole: true,
                                    ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              appState.activeLoans.isEmpty
                                  ? 'SLoan, GLoan, custom'
                                  : '${appState.activeLoans.length} active',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              const LoansBillsView(initialTabIndex: 1),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Icon(
                                  Icons.receipt_long_outlined,
                                  size: 18,
                                  color: theme.colorScheme.primary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Bills',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              appState.activeBills.isEmpty
                                  ? 'Track bills'
                                  : CurrencyFormatter.format(
                                      appState.dueThisPeriodBillsMinor,
                                      symbol: symbol,
                                      compactWhole: true,
                                    ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              appState.activeBills.isEmpty
                                  ? 'Meralco, PLDT, water'
                                  : 'Due this payday',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SectionHeader(
              title: 'Accounts & Wallets',
              actionLabel: 'Manage',
              onAction: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const AccountsView()),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 98,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: appState.accounts.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final item = appState.accounts[index];
                  return SizedBox(
                    width: 164,
                    child: Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const AccountsView(),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  AccountAvatar(
                                    account: item.account,
                                    size: 28,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      item.account.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                CurrencyFormatter.format(
                                  item.balanceMinor,
                                  symbol: symbol,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (appState.budgetProgress.isNotEmpty) ...<Widget>[
              const SizedBox(height: 20),
              _SectionHeader(
                title: 'Pay-Period Budgets',
                actionLabel: 'See all',
                onAction: onOpenBudgetsTab,
              ),
              const SizedBox(height: 8),
              for (final progress in appState.budgetProgress.take(3))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: BudgetProgressCard(
                    progress: progress,
                    currencySymbol: symbol,
                    onTap: onOpenBudgetsTab,
                  ),
                ),
            ],
            const SizedBox(height: 20),
            _SectionHeader(
              title: 'Recent Transactions',
              actionLabel: 'See all',
              onAction: onOpenTransactionsTab,
            ),
            const SizedBox(height: 8),
            if (appState.recentTransactions.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: <Widget>[
                      Icon(
                        Icons.add_circle_outline_rounded,
                        size: 38,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'No transactions in this pay period yet',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tap + Add below to log your first expense or payday income.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              Card(
                child: Column(
                  children: <Widget>[
                    for (final tx in appState.recentTransactions)
                      TransactionTile(
                        transaction: tx,
                        appState: appState,
                        showDate: true,
                        onTap: () =>
                            TransactionFormSheet.show(context, existing: tx),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CashFlowStat extends StatelessWidget {
  const _CashFlowStat({
    required this.label,
    required this.amountText,
    required this.color,
  });

  final String label;
  final String amountText;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          amountText,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        TextButton(onPressed: onAction, child: Text(actionLabel)),
      ],
    );
  }
}
