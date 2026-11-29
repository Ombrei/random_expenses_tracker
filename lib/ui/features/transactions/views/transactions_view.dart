import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../../domain/models/finance_transaction.dart';
import '../../../core/app_state.dart';
import '../../../core/currency_formatter.dart';
import '../../../core/widgets/period_selector_bar.dart';
import '../../../core/widgets/transaction_tile.dart';
import '../view_models/transactions_view_model.dart';
import 'transaction_form_sheet.dart';

/// Filterable, date-grouped ledger of all logged transactions.
class TransactionsView extends StatefulWidget {
  const TransactionsView({super.key});

  @override
  State<TransactionsView> createState() => _TransactionsViewState();
}

class _TransactionsViewState extends State<TransactionsView> {
  late final TransactionsViewModel _viewModel;
  final TextEditingController _searchController = TextEditingController();
  int _lastSyncedRevision = -1;

  @override
  void initState() {
    super.initState();
    final appState = context.read<AppState>();
    _viewModel = TransactionsViewModel(
      transactionRepo: appState.transactionRepo,
    );
    _lastSyncedRevision = appState.dataRevision;
    _viewModel.load(appState.selectedPeriod);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    if (appState.dataRevision != _lastSyncedRevision) {
      _lastSyncedRevision = appState.dataRevision;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _viewModel.load(appState.selectedPeriod);
        }
      });
    }

    final theme = Theme.of(context);
    final symbol = appState.settings.currencySymbol;

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final grouped = _groupByDate(_viewModel.transactions);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Transactions'),
            actions: <Widget>[
              if (_viewModel.hasActiveFilters)
                TextButton(
                  onPressed: () {
                    _searchController.clear();
                    _viewModel.clearFilters(appState.selectedPeriod);
                  },
                  child: const Text('Reset'),
                ),
            ],
          ),
          body: Column(
            children: <Widget>[
              if (_viewModel.currentPeriodOnly)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: PeriodSelectorBar(
                    period: appState.selectedPeriod,
                    onPrevious: appState.selectPreviousPeriod,
                    onNext: appState.selectNextPeriod,
                    onTapToday: appState.resetToCurrentPeriod,
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search notes or categories...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _searchController.clear();
                              _viewModel.setSearchQuery(
                                '',
                                appState.selectedPeriod,
                              );
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                  onChanged: (value) =>
                      _viewModel.setSearchQuery(value, appState.selectedPeriod),
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: <Widget>[
                    FilterChip(
                      selected: _viewModel.currentPeriodOnly,
                      label: Text(
                        _viewModel.currentPeriodOnly
                            ? 'Pay Period'
                            : 'All Time',
                      ),
                      onSelected: (val) => _viewModel.setCurrentPeriodOnly(
                        val,
                        appState.selectedPeriod,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildTypeChip(
                      label: 'All',
                      type: null,
                      appState: appState,
                    ),
                    const SizedBox(width: 6),
                    _buildTypeChip(
                      label: 'Expenses',
                      type: TransactionType.expense,
                      appState: appState,
                    ),
                    const SizedBox(width: 6),
                    _buildTypeChip(
                      label: 'Income',
                      type: TransactionType.income,
                      appState: appState,
                    ),
                    const SizedBox(width: 6),
                    _buildTypeChip(
                      label: 'Transfers',
                      type: TransactionType.transfer,
                      appState: appState,
                    ),
                    const SizedBox(width: 8),
                    ActionChip(
                      avatar: const Icon(Icons.tune_rounded, size: 16),
                      label: Text(_moreFilterLabel(appState)),
                      onPressed: () => _openFilterSheet(context, appState),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: _viewModel.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : grouped.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                Icons.receipt_long_outlined,
                                size: 52,
                                color: theme.colorScheme.outline,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No transactions found',
                                style: theme.textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Tap + Add to log an expense, income, or transfer.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                        itemCount: grouped.length,
                        itemBuilder: (context, index) {
                          final group = grouped[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Card(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: <Widget>[
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      14,
                                      12,
                                      14,
                                      4,
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: <Widget>[
                                        Text(
                                          _formatDayHeader(group.date),
                                          style: theme.textTheme.labelLarge
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                        Text(
                                          CurrencyFormatter.format(
                                            group.netMinor,
                                            symbol: symbol,
                                            showSign: true,
                                          ),
                                          style: theme.textTheme.labelMedium
                                              ?.copyWith(
                                                color: theme
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Divider(height: 8),
                                  for (final tx in group.items)
                                    Dismissible(
                                      key: ValueKey<String>(tx.id),
                                      direction: DismissDirection.endToStart,
                                      background: Container(
                                        alignment: Alignment.centerRight,
                                        padding: const EdgeInsets.only(
                                          right: 20,
                                        ),
                                        color: theme.colorScheme.error,
                                        child: Icon(
                                          Icons.delete_outline,
                                          color: theme.colorScheme.onError,
                                        ),
                                      ),
                                      onDismissed: (_) async {
                                        final messenger = ScaffoldMessenger.of(
                                          context,
                                        );
                                        await appState.deleteTransaction(tx.id);
                                        messenger.showSnackBar(
                                          SnackBar(
                                            content: const Text(
                                              'Transaction deleted',
                                            ),
                                            action: SnackBarAction(
                                              label: 'Undo',
                                              onPressed: () =>
                                                  appState.saveTransaction(tx),
                                            ),
                                          ),
                                        );
                                      },
                                      child: TransactionTile(
                                        transaction: tx,
                                        appState: appState,
                                        onTap: () => TransactionFormSheet.show(
                                          context,
                                          existing: tx,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTypeChip({
    required String label,
    required TransactionType? type,
    required AppState appState,
  }) {
    return ChoiceChip(
      selected: _viewModel.typeFilter == type,
      label: Text(label),
      onSelected: (_) =>
          _viewModel.setTypeFilter(type, appState.selectedPeriod),
    );
  }

  String _moreFilterLabel(AppState appState) {
    final active = <String>[];
    if (_viewModel.accountFilterId != null) {
      active.add(
        appState.accountById(_viewModel.accountFilterId!)?.name ?? 'Account',
      );
    }
    if (_viewModel.categoryFilterId != null) {
      active.add(
        appState.categoryById(_viewModel.categoryFilterId)?.name ?? 'Category',
      );
    }
    if (_viewModel.tagFilterId != null) {
      active.add(
        '#${appState.tagById(_viewModel.tagFilterId!)?.name ?? 'Tag'}',
      );
    }
    return active.isEmpty ? 'Filters' : active.join(' • ');
  }

  Future<void> _openFilterSheet(BuildContext context, AppState appState) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetCtx) {
        return ListenableBuilder(
          listenable: _viewModel,
          builder: (_, _) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      'Filter by Account, Category, or Tag',
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String?>(
                      initialValue: _viewModel.accountFilterId,
                      decoration: const InputDecoration(labelText: 'Account'),
                      items: <DropdownMenuItem<String?>>[
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('All Accounts'),
                        ),
                        ...appState.allAccounts.map(
                          (item) => DropdownMenuItem<String?>(
                            value: item.account.id,
                            child: Text(item.account.name),
                          ),
                        ),
                      ],
                      onChanged: (val) => _viewModel.setAccountFilter(
                        val,
                        appState.selectedPeriod,
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String?>(
                      initialValue: _viewModel.categoryFilterId,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: <DropdownMenuItem<String?>>[
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('All Categories'),
                        ),
                        ...appState.allCategories.map(
                          (cat) => DropdownMenuItem<String?>(
                            value: cat.id,
                            child: Text(cat.name),
                          ),
                        ),
                      ],
                      onChanged: (val) => _viewModel.setCategoryFilter(
                        val,
                        appState.selectedPeriod,
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String?>(
                      initialValue: _viewModel.tagFilterId,
                      decoration: const InputDecoration(labelText: 'Tag'),
                      items: <DropdownMenuItem<String?>>[
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('All Tags'),
                        ),
                        ...appState.tags.map(
                          (tag) => DropdownMenuItem<String?>(
                            value: tag.id,
                            child: Text('#${tag.name}'),
                          ),
                        ),
                      ],
                      onChanged: (val) =>
                          _viewModel.setTagFilter(val, appState.selectedPeriod),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => Navigator.pop(sheetCtx),
                      child: const Text('Done'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  List<_DayGroup> _groupByDate(List<FinanceTransaction> items) {
    final groups = <DateTime, List<FinanceTransaction>>{};
    for (final tx in items) {
      final day = DateTime(tx.date.year, tx.date.month, tx.date.day);
      groups.putIfAbsent(day, () => <FinanceTransaction>[]).add(tx);
    }
    final sortedDays = groups.keys.toList()..sort((a, b) => b.compareTo(a));
    return sortedDays.map((day) {
      final list = groups[day]!;
      var net = 0;
      for (final tx in list) {
        if (tx.type == TransactionType.income) {
          net += tx.amountMinor;
        } else if (tx.type == TransactionType.expense) {
          net -= tx.amountMinor;
        }
      }
      return _DayGroup(date: day, items: list, netMinor: net);
    }).toList();
  }

  String _formatDayHeader(DateTime day) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (day == today) return 'Today • ${DateFormat('MMM d').format(day)}';
    if (day == today.subtract(const Duration(days: 1))) {
      return 'Yesterday • ${DateFormat('MMM d').format(day)}';
    }
    return DateFormat('EEE, MMM d, y').format(day);
  }
}

class _DayGroup {
  const _DayGroup({
    required this.date,
    required this.items,
    required this.netMinor,
  });

  final DateTime date;
  final List<FinanceTransaction> items;
  final int netMinor;
}
