import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../../domain/models/category.dart';
import '../../../../domain/models/finance_transaction.dart';
import '../../../../domain/models/recurring_rule.dart';
import '../../../core/app_state.dart';
import '../../../core/app_theme.dart';
import '../../../core/currency_formatter.dart';

/// Manages recurring bills, subscriptions, and payday income schedules.
class RecurringView extends StatelessWidget {
  const RecurringView({super.key});

  static const Uuid _uuid = Uuid();

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final theme = Theme.of(context);
    final colors = theme.extension<FinanceColors>() ?? FinanceColors.light;
    final symbol = appState.settings.currencySymbol;
    final rules = appState.recurringRules;

    return Scaffold(
      appBar: AppBar(title: const Text('Recurring & Subscriptions')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showRuleForm(context, appState),
        icon: const Icon(Icons.add),
        label: const Text('New Rule'),
      ),
      body: rules.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.autorenew_rounded,
                      size: 52,
                      color: theme.colorScheme.outline,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No recurring rules yet',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Add your 13th & 28th salary, rent, or subscriptions. Due items auto-post when you open the app.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              itemCount: rules.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final rule = rules[index];
                final acc = appState.accountById(rule.accountId);
                final Color amountColor;
                switch (rule.type) {
                  case TransactionType.income:
                    amountColor = colors.income;
                  case TransactionType.expense:
                    amountColor = colors.expense;
                  case TransactionType.transfer:
                    amountColor = colors.transfer;
                }

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: InkWell(
                                onTap: () => _showRuleForm(
                                  context,
                                  appState,
                                  existing: rule,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      rule.title,
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${_frequencySummary(rule)} • ${acc?.name ?? ''}',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Text(
                              CurrencyFormatter.format(
                                rule.type == TransactionType.expense
                                    ? -rule.amountMinor
                                    : rule.amountMinor,
                                symbol: symbol,
                                showSign: rule.type == TransactionType.income,
                              ),
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: amountColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Switch(
                              value: rule.isActive,
                              onChanged: (_) =>
                                  appState.toggleRecurringRule(rule),
                            ),
                          ],
                        ),
                        const Divider(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Text(
                              rule.isActive
                                  ? 'Next due: ${DateFormat('MMM d, y').format(rule.nextRunDate)}'
                                  : 'Paused',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                TextButton(
                                  onPressed: () => _showRuleForm(
                                    context,
                                    appState,
                                    existing: rule,
                                  ),
                                  child: const Text('Edit'),
                                ),
                                FilledButton.tonal(
                                  onPressed: () async {
                                    await appState.postRecurringRuleNow(rule);
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Posted "${rule.title}" today.',
                                        ),
                                      ),
                                    );
                                  },
                                  child: const Text('Post Now'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  String _frequencySummary(RecurringRule rule) {
    if (rule.frequency == RecurrenceFrequency.semiMonthly) {
      return 'Every ${rule.dayOfMonth} & ${rule.secondDayOfMonth ?? 28}';
    }
    return rule.frequency.label;
  }

  Future<void> _showRuleForm(
    BuildContext context,
    AppState appState, {
    RecurringRule? existing,
  }) async {
    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController(text: existing?.title ?? '');
    final amountController = TextEditingController(
      text: existing != null
          ? CurrencyFormatter.toEditableDecimal(existing.amountMinor)
          : '',
    );
    final noteController = TextEditingController(text: existing?.note ?? '');

    var type = existing?.type ?? TransactionType.expense;
    var frequency = existing?.frequency ?? RecurrenceFrequency.monthly;
    var nextRunDate = existing?.nextRunDate ?? DateTime.now();
    var dayOfMonth = existing?.dayOfMonth ?? appState.settings.payday1;
    var secondDayOfMonth =
        existing?.secondDayOfMonth ?? appState.settings.payday2;

    final accounts = appState.accounts;
    String? accountId =
        existing?.accountId ??
        (accounts.isNotEmpty ? accounts.first.account.id : null);
    String? toAccountId =
        existing?.toAccountId ??
        (accounts.length > 1 ? accounts[1].account.id : null);
    String? categoryId = existing?.categoryId;

    String? pickDefaultCat(TransactionType t) {
      if (t == TransactionType.transfer) return null;
      final catType = t == TransactionType.income
          ? CategoryType.income
          : CategoryType.expense;
      final list = appState.categories.where((c) => c.type == catType).toList();
      return list.isNotEmpty ? list.first.id : null;
    }

    categoryId ??= pickDefaultCat(type);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final inset = MediaQuery.of(ctx).viewInsets.bottom;
            final filteredCats = type == TransactionType.transfer
                ? const <Category>[]
                : appState.categories
                      .where(
                        (c) =>
                            c.type ==
                            (type == TransactionType.income
                                ? CategoryType.income
                                : CategoryType.expense),
                      )
                      .toList();

            return Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, inset + 24),
              child: SingleChildScrollView(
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
                            existing == null
                                ? 'New Recurring Rule'
                                : 'Edit Recurring Rule',
                            style: Theme.of(ctx).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          if (existing != null)
                            IconButton(
                              onPressed: () async {
                                Navigator.pop(sheetCtx);
                                await appState.deleteRecurringRule(existing.id);
                              },
                              icon: Icon(
                                Icons.delete_outline,
                                color: Theme.of(ctx).colorScheme.error,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SegmentedButton<TransactionType>(
                        segments: const <ButtonSegment<TransactionType>>[
                          ButtonSegment<TransactionType>(
                            value: TransactionType.expense,
                            label: Text('Expense'),
                          ),
                          ButtonSegment<TransactionType>(
                            value: TransactionType.income,
                            label: Text('Income'),
                          ),
                          ButtonSegment<TransactionType>(
                            value: TransactionType.transfer,
                            label: Text('Transfer'),
                          ),
                        ],
                        selected: <TransactionType>{type},
                        onSelectionChanged: (sel) {
                          setSheetState(() {
                            type = sel.first;
                            categoryId = pickDefaultCat(type);
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: titleController,
                        decoration: const InputDecoration(
                          labelText: 'Title',
                          hintText:
                              'e.g., Payday Salary, Internet Bill, Netflix',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter a title'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: amountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                        ],
                        decoration: InputDecoration(
                          labelText: 'Amount',
                          prefixText: '${appState.settings.currencySymbol} ',
                        ),
                        validator: (v) {
                          if (v == null ||
                              CurrencyFormatter.parseMinorUnits(v) == null) {
                            return 'Enter a valid amount';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<RecurrenceFrequency>(
                        initialValue: frequency,
                        decoration: const InputDecoration(
                          labelText: 'Frequency',
                        ),
                        items: RecurrenceFrequency.values
                            .map(
                              (f) => DropdownMenuItem<RecurrenceFrequency>(
                                value: f,
                                child: Text(f.label),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setSheetState(() => frequency = v);
                          }
                        },
                      ),
                      if (frequency ==
                          RecurrenceFrequency.semiMonthly) ...<Widget>[
                        const SizedBox(height: 12),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: DropdownButtonFormField<int>(
                                initialValue: dayOfMonth.clamp(1, 31),
                                decoration: const InputDecoration(
                                  labelText: '1st Day',
                                ),
                                items: List<DropdownMenuItem<int>>.generate(
                                  31,
                                  (i) => DropdownMenuItem<int>(
                                    value: i + 1,
                                    child: Text('Day ${i + 1}'),
                                  ),
                                ),
                                onChanged: (v) {
                                  if (v != null) {
                                    setSheetState(() => dayOfMonth = v);
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: DropdownButtonFormField<int>(
                                initialValue: secondDayOfMonth.clamp(1, 31),
                                decoration: const InputDecoration(
                                  labelText: '2nd Day',
                                ),
                                items: List<DropdownMenuItem<int>>.generate(
                                  31,
                                  (i) => DropdownMenuItem<int>(
                                    value: i + 1,
                                    child: Text('Day ${i + 1}'),
                                  ),
                                ),
                                onChanged: (v) {
                                  if (v != null) {
                                    setSheetState(() => secondDayOfMonth = v);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue:
                            accounts.any((a) => a.account.id == accountId)
                            ? accountId
                            : null,
                        decoration: InputDecoration(
                          labelText: type == TransactionType.transfer
                              ? 'From Account'
                              : 'Account',
                        ),
                        items: accounts
                            .map(
                              (a) => DropdownMenuItem<String>(
                                value: a.account.id,
                                child: Text(a.account.name),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setSheetState(() => accountId = v),
                      ),
                      if (type == TransactionType.transfer) ...<Widget>[
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue:
                              accounts.any((a) => a.account.id == toAccountId)
                              ? toAccountId
                              : null,
                          decoration: const InputDecoration(
                            labelText: 'To Account',
                          ),
                          items: accounts
                              .map(
                                (a) => DropdownMenuItem<String>(
                                  value: a.account.id,
                                  child: Text(a.account.name),
                                ),
                              )
                              .toList(),
                          onChanged: (v) =>
                              setSheetState(() => toAccountId = v),
                        ),
                      ] else ...<Widget>[
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue:
                              filteredCats.any((c) => c.id == categoryId)
                              ? categoryId
                              : null,
                          decoration: const InputDecoration(
                            labelText: 'Category',
                          ),
                          items: filteredCats
                              .map(
                                (c) => DropdownMenuItem<String>(
                                  value: c.id,
                                  child: Text(c.name),
                                ),
                              )
                              .toList(),
                          onChanged: (v) => setSheetState(() => categoryId = v),
                        ),
                      ],
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: nextRunDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2100),
                          );
                          if (picked != null) {
                            setSheetState(() => nextRunDate = picked);
                          }
                        },
                        icon: const Icon(Icons.event_outlined, size: 18),
                        label: Text(
                          'Next Due Date: ${DateFormat('MMM d, y').format(nextRunDate)}',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: noteController,
                        decoration: const InputDecoration(
                          labelText: 'Note (optional)',
                        ),
                      ),
                      const SizedBox(height: 18),
                      FilledButton(
                        onPressed: () async {
                          if (!formKey.currentState!.validate()) return;
                          if (accountId == null) return;
                          if (type == TransactionType.transfer &&
                              (toAccountId == null ||
                                  toAccountId == accountId)) {
                            return;
                          }
                          final amountMinor = CurrencyFormatter.parseMinorUnits(
                            amountController.text,
                          );
                          if (amountMinor == null) return;

                          final resolvedDay =
                              frequency == RecurrenceFrequency.semiMonthly
                              ? dayOfMonth
                              : nextRunDate.day;

                          final rule = RecurringRule(
                            id: existing?.id ?? 'rec_${_uuid.v4()}',
                            title: titleController.text.trim(),
                            type: type,
                            amountMinor: amountMinor,
                            accountId: accountId!,
                            toAccountId: type == TransactionType.transfer
                                ? toAccountId
                                : null,
                            categoryId: type == TransactionType.transfer
                                ? null
                                : categoryId,
                            frequency: frequency,
                            dayOfMonth: resolvedDay,
                            secondDayOfMonth:
                                frequency == RecurrenceFrequency.semiMonthly
                                ? secondDayOfMonth
                                : null,
                            nextRunDate: DateTime(
                              nextRunDate.year,
                              nextRunDate.month,
                              nextRunDate.day,
                            ),
                            isActive: existing?.isActive ?? true,
                            lastAutoPostedAt: existing?.lastAutoPostedAt,
                            note: noteController.text.trim(),
                          );
                          Navigator.pop(sheetCtx);
                          await appState.saveRecurringRule(rule);
                        },
                        child: const Text('Save Recurring Rule'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    titleController.dispose();
    amountController.dispose();
    noteController.dispose();
  }
}
