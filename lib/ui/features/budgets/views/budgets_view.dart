import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../../domain/models/budget.dart';
import '../../../../domain/models/category.dart';
import '../../../core/app_state.dart';
import '../../../core/currency_formatter.dart';
import '../../../core/widgets/budget_progress_card.dart';
import '../../../core/widgets/period_selector_bar.dart';

/// Manages overall and per-category payday-aligned budgets.
class BudgetsView extends StatelessWidget {
  const BudgetsView({super.key});

  static const Uuid _uuid = Uuid();

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final theme = Theme.of(context);
    final symbol = appState.settings.currencySymbol;
    final progressList = appState.budgetProgress;

    final overall = progressList.where((p) => p.budget.isOverall).toList();
    final categoryBudgets = progressList
        .where((p) => !p.budget.isOverall)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Budgets'),
        actions: <Widget>[
          IconButton(
            onPressed: () => _showBudgetForm(context, appState),
            icon: const Icon(Icons.add_chart_outlined),
            tooltip: 'Add budget',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        children: <Widget>[
          PeriodSelectorBar(
            period: appState.selectedPeriod,
            onPrevious: appState.selectPreviousPeriod,
            onNext: appState.selectNextPeriod,
            onTapToday: appState.resetToCurrentPeriod,
          ),
          const SizedBox(height: 12),
          if (overall.isEmpty)
            Card(
              child: ListTile(
                leading: const Icon(Icons.account_balance_wallet_outlined),
                title: const Text('Set an Overall Pay-Period Budget'),
                subtitle: const Text(
                  'Track total spending and daily safe-to-spend until next payday.',
                ),
                trailing: FilledButton.tonal(
                  onPressed: () =>
                      _showBudgetForm(context, appState, forceOverall: true),
                  child: const Text('Set'),
                ),
              ),
            )
          else
            BudgetProgressCard(
              progress: overall.first,
              currencySymbol: symbol,
              onTap: () => _showBudgetForm(
                context,
                appState,
                existing: overall.first.budget,
              ),
            ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                'Category Limits',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              TextButton.icon(
                onPressed: () => _showBudgetForm(context, appState),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add Category Limit'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (categoryBudgets.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: <Widget>[
                    Icon(
                      Icons.pie_chart_outline_rounded,
                      size: 42,
                      color: theme.colorScheme.outline,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No category budgets yet',
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Create spending limits for Food, Transport, Shopping, or Bills per payday cycle.',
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
            for (final item in categoryBudgets)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: BudgetProgressCard(
                  progress: item,
                  currencySymbol: symbol,
                  onTap: () =>
                      _showBudgetForm(context, appState, existing: item.budget),
                ),
              ),
        ],
      ),
    );
  }

  Future<void> _showBudgetForm(
    BuildContext context,
    AppState appState, {
    Budget? existing,
    bool forceOverall = false,
  }) async {
    final formKey = GlobalKey<FormState>();
    final limitController = TextEditingController(
      text: existing != null
          ? CurrencyFormatter.toEditableDecimal(existing.limitMinor)
          : '',
    );
    var threshold = existing?.alertThresholdPercent ?? 80;
    var isOverall = existing?.isOverall ?? forceOverall;
    final expenseCategories = appState.categories
        .where((c) => c.type == CategoryType.expense)
        .toList();
    final usedCategoryIds = appState.budgetProgress
        .where(
          (p) => p.budget.categoryId != null && p.budget.id != existing?.id,
        )
        .map((p) => p.budget.categoryId!)
        .toSet();
    final availableCategories = expenseCategories
        .where((c) => !usedCategoryIds.contains(c.id))
        .toList();
    String? selectedCategoryId =
        existing?.categoryId ??
        (availableCategories.isNotEmpty ? availableCategories.first.id : null);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final inset = MediaQuery.of(ctx).viewInsets.bottom;
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, inset + 24),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          existing == null ? 'New Budget' : 'Edit Budget',
                          style: Theme.of(ctx).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        if (existing != null)
                          IconButton(
                            onPressed: () async {
                              Navigator.pop(sheetCtx);
                              await appState.deleteBudget(existing.id);
                            },
                            icon: Icon(
                              Icons.delete_outline,
                              color: Theme.of(ctx).colorScheme.error,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (existing == null && !forceOverall)
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Overall Pay-Period Budget'),
                        subtitle: const Text(
                          'Track total expenses across all categories',
                        ),
                        value: isOverall,
                        onChanged: (val) =>
                            setSheetState(() => isOverall = val),
                      ),
                    if (!isOverall) ...<Widget>[
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue:
                            availableCategories.any(
                              (c) => c.id == selectedCategoryId,
                            )
                            ? selectedCategoryId
                            : null,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                        ),
                        items: availableCategories
                            .map(
                              (c) => DropdownMenuItem<String>(
                                value: c.id,
                                child: Text(c.name),
                              ),
                            )
                            .toList(),
                        onChanged: existing != null
                            ? null
                            : (val) =>
                                  setSheetState(() => selectedCategoryId = val),
                        validator: (val) => !isOverall && val == null
                            ? 'Choose a category'
                            : null,
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: limitController,
                      autofocus: true,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: <TextInputFormatter>[
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                      ],
                      decoration: InputDecoration(
                        labelText: 'Pay-Period Limit',
                        prefixText: '${appState.settings.currencySymbol} ',
                      ),
                      validator: (value) {
                        if (value == null ||
                            CurrencyFormatter.parseMinorUnits(value) == null) {
                          return 'Enter a valid limit greater than 0';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Warning alert at $threshold% used',
                      style: Theme.of(ctx).textTheme.labelLarge,
                    ),
                    Slider(
                      value: threshold.toDouble(),
                      min: 50,
                      max: 95,
                      divisions: 9,
                      label: '$threshold%',
                      onChanged: (val) =>
                          setSheetState(() => threshold = val.round()),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () async {
                        if (!formKey.currentState!.validate()) return;
                        final limitMinor = CurrencyFormatter.parseMinorUnits(
                          limitController.text,
                        );
                        if (limitMinor == null) return;
                        final budget = Budget(
                          id: existing?.id ?? 'bgt_${_uuid.v4()}',
                          categoryId: isOverall ? null : selectedCategoryId,
                          limitMinor: limitMinor,
                          alertThresholdPercent: threshold,
                        );
                        Navigator.pop(sheetCtx);
                        await appState.saveBudget(budget);
                      },
                      child: const Text('Save Budget'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    limitController.dispose();
  }
}
