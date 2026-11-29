import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../data/repositories/transaction_repository.dart';
import '../../../../domain/models/account.dart';
import '../../../../domain/models/finance_transaction.dart';
import '../../../../domain/models/pay_period.dart';
import '../../../core/app_state.dart';
import '../../../core/app_theme.dart';
import '../../../core/currency_formatter.dart';
import '../../../core/icon_catalog.dart';
import '../../../core/widgets/account_avatar.dart';
import '../../../core/widgets/period_selector_bar.dart';
import '../../../core/widgets/transaction_tile.dart';
import '../../transactions/views/transaction_form_sheet.dart';

/// One-click summary of all expenses, category totals, allowance subtotal,
/// wallet breakdown, and copy/share report for a payday period.
class PaydaySummaryView extends StatefulWidget {
  const PaydaySummaryView({super.key});

  @override
  State<PaydaySummaryView> createState() => _PaydaySummaryViewState();
}

class _PaydaySummaryViewState extends State<PaydaySummaryView> {
  List<FinanceTransaction> _periodTransactions = const <FinanceTransaction>[];
  bool _isLoading = true;
  int _lastRevision = -1;

  @override
  void initState() {
    super.initState();
    final appState = context.read<AppState>();
    _lastRevision = appState.dataRevision;
    _loadPeriod(appState);
  }

  Future<void> _loadPeriod(AppState appState) async {
    if (mounted) {
      setState(() => _isLoading = true);
    }
    final period = appState.selectedPeriod;
    final items = await appState.transactionRepo.getTransactions(
      filter: TransactionFilter(
        startDate: period.start,
        exclusiveEndDate: period.exclusiveEnd,
      ),
    );
    if (!mounted) return;
    setState(() {
      _periodTransactions = items;
      _isLoading = false;
    });
  }

  String _buildPlainTextReport(AppState appState, _SummaryData data) {
    final symbol = appState.settings.currencySymbol;
    final periodLabel = appState.selectedPeriod.formatLabel(includeYear: true);
    final buf = StringBuffer()
      ..writeln('Payday Expense Summary ($periodLabel)')
      ..writeln(
        'Income: ${CurrencyFormatter.format(data.totalIncomeMinor, symbol: symbol)}',
      )
      ..writeln(
        'Total Expenses: ${CurrencyFormatter.format(data.totalExpenseMinor, symbol: symbol)} (${data.expenses.length} items)',
      )
      ..writeln(
        'Net: ${CurrencyFormatter.format(data.netMinor, symbol: symbol, showSign: true)}',
      );

    if (data.allowanceTotalMinor > 0) {
      buf.writeln(
        'Allowances Subtotal: ${CurrencyFormatter.format(data.allowanceTotalMinor, symbol: symbol)}',
      );
    }

    if (data.byCategory.isNotEmpty) {
      buf.writeln('\nExpenses by Category:');
      for (final row in data.byCategory) {
        buf.writeln(
          '• ${row.name}: ${CurrencyFormatter.format(row.amountMinor, symbol: symbol)} '
          '(${row.percent.toStringAsFixed(0)}%, ${row.count}x)',
        );
      }
    }

    if (data.byAccount.isNotEmpty) {
      buf.writeln('\nExpenses by Wallet:');
      for (final row in data.byAccount) {
        buf.writeln(
          '• ${row.name}: ${CurrencyFormatter.format(row.amountMinor, symbol: symbol)}',
        );
      }
    }

    return buf.toString().trim();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    if (appState.dataRevision != _lastRevision) {
      _lastRevision = appState.dataRevision;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _loadPeriod(appState);
        }
      });
    }

    final theme = Theme.of(context);
    final colors = theme.extension<FinanceColors>() ?? FinanceColors.light;
    final symbol = appState.settings.currencySymbol;
    final period = appState.selectedPeriod;
    final data = _computeSummary(appState, period, _periodTransactions);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Payday Summary'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Copy text summary',
            icon: const Icon(Icons.copy_outlined),
            onPressed: () async {
              final text = _buildPlainTextReport(appState, data);
              await Clipboard.setData(ClipboardData(text: text));
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Payday summary copied')),
              );
            },
          ),
          IconButton(
            tooltip: 'Share text summary',
            icon: const Icon(Icons.ios_share_rounded),
            onPressed: () async {
              final text = _buildPlainTextReport(appState, data);
              await SharePlus.instance.share(ShareParams(text: text));
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 48),
              children: <Widget>[
                PeriodSelectorBar(
                  period: period,
                  onPrevious: appState.selectPreviousPeriod,
                  onNext: appState.selectNextPeriod,
                  onTapToday: appState.resetToCurrentPeriod,
                ),
                const SizedBox(height: 10),
                Card(
                  color: theme.colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Total Expenses This Payday',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer
                                .withValues(alpha: 0.8),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          CurrencyFormatter.format(
                            data.totalExpenseMinor,
                            symbol: symbol,
                          ),
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${data.expenses.length} ${data.expenses.length == 1 ? 'expense' : 'expenses'} '
                          '• Avg ${CurrencyFormatter.format(data.avgDailyExpenseMinor, symbol: symbol)}/day',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer
                                .withValues(alpha: 0.85),
                          ),
                        ),
                        const Divider(height: 22),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: _MiniStat(
                                label: 'Income',
                                value: CurrencyFormatter.format(
                                  data.totalIncomeMinor,
                                  symbol: symbol,
                                ),
                                color: colors.income,
                              ),
                            ),
                            Expanded(
                              child: _MiniStat(
                                label: 'Net Left',
                                value: CurrencyFormatter.format(
                                  data.netMinor,
                                  symbol: symbol,
                                  showSign: true,
                                ),
                                color: data.netMinor >= 0
                                    ? colors.income
                                    : colors.expense,
                              ),
                            ),
                            if (data.allowanceTotalMinor > 0)
                              Expanded(
                                child: _MiniStat(
                                  label: 'Allowances',
                                  value: CurrencyFormatter.format(
                                    data.allowanceTotalMinor,
                                    symbol: symbol,
                                  ),
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Expenses by Category',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                if (data.byCategory.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'No expenses logged in ${period.formatLabel()}.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  )
                else
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: <Widget>[
                          for (final row in data.byCategory)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Row(
                                    children: <Widget>[
                                      Container(
                                        width: 32,
                                        height: 32,
                                        decoration: BoxDecoration(
                                          color: Color(row.colorValue)
                                              .withValues(alpha: 0.14),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: Icon(
                                          IconCatalog.byCode(row.iconCode),
                                          size: 17,
                                          color: Color(row.colorValue),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: <Widget>[
                                            Text(
                                              row.name,
                                              style: theme.textTheme.bodyMedium
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                            ),
                                            Text(
                                              '${row.count} ${row.count == 1 ? 'item' : 'items'} • ${row.percent.toStringAsFixed(1)}%',
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                    color: theme
                                                        .colorScheme
                                                        .onSurfaceVariant,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        CurrencyFormatter.format(
                                          row.amountMinor,
                                          symbol: symbol,
                                        ),
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(99),
                                    child: LinearProgressIndicator(
                                      value: (row.percent / 100.0).clamp(0, 1),
                                      minHeight: 6,
                                      backgroundColor: theme
                                          .colorScheme
                                          .surfaceContainerHighest,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Color(row.colorValue),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                if (data.byAccount.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 18),
                  Text(
                    'Expenses by Wallet',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Column(
                      children: <Widget>[
                        for (final row in data.byAccount)
                          ListTile(
                            leading: row.account != null
                                ? AccountAvatar(account: row.account!, size: 36)
                                : Icon(
                                    IconCatalog.byCode(
                                      row.iconCode,
                                      fallback:
                                          Icons.account_balance_wallet_outlined,
                                    ),
                                    color: Color(row.colorValue),
                                  ),
                            title: Text(row.name),
                            subtitle: Text(
                              '${row.count} ${row.count == 1 ? 'expense' : 'expenses'}',
                            ),
                            trailing: Text(
                              CurrencyFormatter.format(
                                row.amountMinor,
                                symbol: symbol,
                              ),
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                if (data.expenses.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 18),
                  Text(
                    'All Expenses (${DateFormat('MMM d').format(period.start)} – ${DateFormat('MMM d').format(period.end)})',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Column(
                      children: <Widget>[
                        for (final tx in data.expenses)
                          TransactionTile(
                            transaction: tx,
                            appState: appState,
                            showDate: true,
                            onTap: () => TransactionFormSheet.show(
                              context,
                              existing: tx,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
    );
  }

  _SummaryData _computeSummary(
    AppState appState,
    PayPeriod period,
    List<FinanceTransaction> allTx,
  ) {
    var totalIncome = 0;
    var totalExpense = 0;
    var allowanceTotal = 0;
    final expenses = <FinanceTransaction>[];

    final catTotals = <String, int>{};
    final catCounts = <String, int>{};
    final accTotals = <String, int>{};
    final accCounts = <String, int>{};

    for (final tx in allTx) {
      if (tx.type == TransactionType.income) {
        totalIncome += tx.amountMinor;
      } else if (tx.type == TransactionType.expense) {
        totalExpense += tx.amountMinor;
        expenses.add(tx);

        final catKey = tx.categoryId ?? '_uncategorized';
        catTotals[catKey] = (catTotals[catKey] ?? 0) + tx.amountMinor;
        catCounts[catKey] = (catCounts[catKey] ?? 0) + 1;

        final cat = appState.categoryById(tx.categoryId);
        if (cat != null && cat.name.toLowerCase().startsWith('allowance')) {
          allowanceTotal += tx.amountMinor;
        }

        accTotals[tx.accountId] =
            (accTotals[tx.accountId] ?? 0) + tx.amountMinor;
        accCounts[tx.accountId] = (accCounts[tx.accountId] ?? 0) + 1;
      }
    }

    final byCategory = catTotals.entries.map((e) {
      final cat = e.key == '_uncategorized'
          ? null
          : appState.categoryById(e.key);
      return _BreakdownRow(
        name: cat?.name ?? 'Uncategorized',
        amountMinor: e.value,
        count: catCounts[e.key] ?? 0,
        percent: totalExpense <= 0 ? 0.0 : (e.value / totalExpense) * 100.0,
        iconCode: cat?.iconCode ?? Icons.category_outlined.codePoint,
        colorValue: cat?.colorValue ?? 0xFF546E7A,
      );
    }).toList()..sort((a, b) => b.amountMinor.compareTo(a.amountMinor));

    final byAccount = accTotals.entries.map((e) {
      final acc = appState.accountById(e.key);
      return _BreakdownRow(
        name: acc?.name ?? 'Account',
        amountMinor: e.value,
        count: accCounts[e.key] ?? 0,
        percent: totalExpense <= 0 ? 0.0 : (e.value / totalExpense) * 100.0,
        iconCode:
            acc?.iconCode ?? Icons.account_balance_wallet_outlined.codePoint,
        colorValue: acc?.colorValue ?? 0xFF0F766E,
        account: acc,
      );
    }).toList()..sort((a, b) => b.amountMinor.compareTo(a.amountMinor));

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final int elapsedDays;
    if (today.isBefore(period.start)) {
      elapsedDays = 1;
    } else if (today.isAfter(period.end)) {
      elapsedDays = period.totalDays;
    } else {
      elapsedDays = today.difference(period.start).inDays + 1;
    }

    final avgDaily = elapsedDays <= 0
        ? 0
        : (totalExpense / elapsedDays).round();

    return _SummaryData(
      totalIncomeMinor: totalIncome,
      totalExpenseMinor: totalExpense,
      allowanceTotalMinor: allowanceTotal,
      avgDailyExpenseMinor: avgDaily,
      expenses: expenses,
      byCategory: byCategory,
      byAccount: byAccount,
    );
  }
}

class _SummaryData {
  const _SummaryData({
    required this.totalIncomeMinor,
    required this.totalExpenseMinor,
    required this.allowanceTotalMinor,
    required this.avgDailyExpenseMinor,
    required this.expenses,
    required this.byCategory,
    required this.byAccount,
  });

  final int totalIncomeMinor;
  final int totalExpenseMinor;
  final int allowanceTotalMinor;
  final int avgDailyExpenseMinor;
  final List<FinanceTransaction> expenses;
  final List<_BreakdownRow> byCategory;
  final List<_BreakdownRow> byAccount;

  int get netMinor => totalIncomeMinor - totalExpenseMinor;
}

class _BreakdownRow {
  const _BreakdownRow({
    required this.name,
    required this.amountMinor,
    required this.count,
    required this.percent,
    required this.iconCode,
    required this.colorValue,
    this.account,
  });

  final String name;
  final int amountMinor;
  final int count;
  final double percent;
  final int iconCode;
  final int colorValue;
  final Account? account;
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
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
            color: theme.colorScheme.onPrimaryContainer.withValues(alpha: 0.75),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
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
