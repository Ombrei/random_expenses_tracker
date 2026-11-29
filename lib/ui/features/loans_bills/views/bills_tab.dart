import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../../domain/models/bill.dart';
import '../../../core/app_state.dart';
import '../../../core/app_theme.dart';
import '../../../core/currency_formatter.dart';
import '../../../core/widgets/account_avatar.dart';

/// Displays recurring Philippine household & utility bills (Meralco, Maynilad,
/// Manila Water, PLDT, Converge, Globe, HOA, Credit Card, Custom Bills) with
/// due status badges and one-tap Mark Paid.
class BillsTab extends StatelessWidget {
  const BillsTab({super.key});

  static const Uuid _uuid = Uuid();

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final theme = Theme.of(context);
    final colors = theme.extension<FinanceColors>() ?? FinanceColors.light;
    final symbol = appState.settings.currencySymbol;
    final activeBills = appState.activeBills;
    final totalMonthlyMinor = activeBills.fold<int>(
      0,
      (sum, b) => sum + b.amountMinor,
    );
    final now = DateTime.now();

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add_bill_fab',
        onPressed: () => _showBillerPicker(context, appState),
        icon: const Icon(Icons.add),
        label: const Text('Add Bill'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: <Widget>[
          Card(
            color: theme.colorScheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Bills Due This Payday',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    CurrencyFormatter.format(
                      appState.dueThisPeriodBillsMinor,
                      symbol: symbol,
                    ),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: theme.colorScheme.onSecondaryContainer,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Est. monthly total (${activeBills.length} bills): '
                    '${CurrencyFormatter.format(totalMonthlyMinor, symbol: symbol)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSecondaryContainer.withValues(
                        alpha: 0.85,
                      ),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (activeBills.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: <Widget>[
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 46,
                      color: theme.colorScheme.outline,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'No bills tracked yet',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Add Meralco, Maynilad, Manila Water, PLDT, Converge, Globe, HOA dues, or any custom monthly bill.',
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
            for (final bill in activeBills)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _BillCard(
                  bill: bill,
                  symbol: symbol,
                  colors: colors,
                  isOverdue: bill.isOverdueAt(now),
                  isDueThisPayday: bill.nextDueDate.isBefore(
                    appState.selectedPeriod.exclusiveEnd,
                  ),
                  onMarkPaid: () => _showPayBillSheet(context, appState, bill),
                  onEdit: () =>
                      _showBillForm(context, appState, existing: bill),
                ),
              ),
        ],
      ),
    );
  }

  Future<void> _showBillerPicker(
    BuildContext context,
    AppState appState,
  ) async {
    var search = '';
    final picked = await showModalBottomSheet<_BillPickerResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetCtx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.82,
          minChildSize: 0.5,
          maxChildSize: 0.94,
          expand: false,
          builder: (ctx, scrollController) {
            return StatefulBuilder(
              builder: (ctx, setSheetState) {
                final q = search.trim().toLowerCase();
                final filtered = q.isEmpty
                    ? PhBillerCatalog.all
                    : PhBillerCatalog.all
                          .where(
                            (b) =>
                                b.name.toLowerCase().contains(q) ||
                                b.subtitle.toLowerCase().contains(q) ||
                                b.category.label.toLowerCase().contains(q),
                          )
                          .toList();

                return Column(
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Text(
                            'Add Monthly Bill',
                            style: Theme.of(ctx).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            decoration: const InputDecoration(
                              hintText:
                                  'Search Meralco, Maynilad, PLDT, Converge...',
                              prefixIcon: Icon(Icons.search_rounded),
                            ),
                            onChanged: (v) => setSheetState(() => search = v),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        controller: scrollController,
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        children: <Widget>[
                          Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Theme.of(ctx)
                                    .colorScheme
                                    .primaryContainer,
                                child: Icon(
                                  Icons.add_circle_outline_rounded,
                                  color: Theme.of(ctx)
                                      .colorScheme
                                      .onPrimaryContainer,
                                ),
                              ),
                              title: const Text(
                                'Custom Bill',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              subtitle: const Text(
                                'Any utility, tuition, helper salary, or monthly bill',
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => Navigator.pop(
                                sheetCtx,
                                const _BillPickerResult(custom: true),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Card(
                            child: Column(
                              children: <Widget>[
                                for (final preset in filtered)
                                  ListTile(
                                    leading: BillerPresetBadge(
                                      preset: preset,
                                      size: 40,
                                    ),
                                    title: Text(
                                      preset.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    subtitle: Text(
                                      '${preset.category.label} • ${preset.subtitle}',
                                    ),
                                    trailing: const Icon(
                                      Icons.add_circle_outline_rounded,
                                    ),
                                    onTap: () => Navigator.pop(
                                      sheetCtx,
                                      _BillPickerResult(preset: preset),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );

    if (picked == null || !context.mounted) return;
    await _showBillForm(context, appState, preset: picked.preset);
  }

  Future<void> _showBillForm(
    BuildContext context,
    AppState appState, {
    Bill? existing,
    BillerPreset? preset,
  }) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(
      text: existing?.name ?? preset?.name ?? '',
    );
    final amountController = TextEditingController(
      text: existing != null
          ? CurrencyFormatter.toEditableDecimal(existing.amountMinor)
          : '',
    );
    final noteController = TextEditingController(text: existing?.note ?? '');

    var category = existing?.category ?? preset?.category ?? BillCategory.other;
    final billerKey = existing?.billerKey ?? preset?.key;
    var nextDueDate = existing?.nextDueDate ?? DateTime.now();
    final accounts = appState.accounts;
    String? accountId =
        existing?.defaultAccountId ??
        (accounts.isNotEmpty ? accounts.first.account.id : null);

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
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          if (preset != null) ...<Widget>[
                            BillerPresetBadge(preset: preset, size: 36),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            child: Text(
                              existing == null ? 'Add Bill' : 'Edit Bill',
                              style: Theme.of(ctx).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          if (existing != null)
                            IconButton(
                              tooltip: 'Delete bill',
                              onPressed: () async {
                                Navigator.pop(sheetCtx);
                                await appState.deleteBill(existing.id);
                              },
                              icon: Icon(
                                Icons.delete_outline,
                                color: Theme.of(ctx).colorScheme.error,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: nameController,
                        decoration: const InputDecoration(
                          labelText: 'Bill Name *',
                          hintText: 'e.g., Meralco, PLDT Home, Maynilad',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter a bill name'
                            : null,
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<BillCategory>(
                        initialValue: category,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                        ),
                        items: BillCategory.values
                            .map(
                              (c) => DropdownMenuItem<BillCategory>(
                                value: c,
                                child: Text(c.label),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setSheetState(() => category = v);
                        },
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: amountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                        ],
                        decoration: InputDecoration(
                          labelText: 'Monthly / Est. Amount *',
                          prefixText: '${appState.settings.currencySymbol} ',
                          helperText: 'You can adjust the exact amount whenever you mark it paid.',
                        ),
                        validator: (v) =>
                            (v == null ||
                                CurrencyFormatter.parseMinorUnits(v) == null)
                            ? 'Enter an amount greater than 0'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: nextDueDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2100),
                          );
                          if (picked != null) {
                            setSheetState(() => nextDueDate = picked);
                          }
                        },
                        icon: const Icon(Icons.event_outlined, size: 18),
                        label: Text(
                          'Next Due Date: ${DateFormat('MMM d, y').format(nextDueDate)}',
                        ),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String?>(
                        initialValue:
                            accounts.any((a) => a.account.id == accountId)
                            ? accountId
                            : null,
                        decoration: const InputDecoration(
                          labelText: 'Default Payment Wallet',
                        ),
                        items: accounts
                            .map(
                              (a) => DropdownMenuItem<String?>(
                                value: a.account.id,
                                child: Row(
                                  children: <Widget>[
                                    AccountAvatar(account: a.account, size: 22),
                                    const SizedBox(width: 8),
                                    Text(a.account.name),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setSheetState(() => accountId = v),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: noteController,
                        decoration: const InputDecoration(
                          labelText: 'Account / Ref # or Note (optional)',
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () async {
                          if (!formKey.currentState!.validate()) return;
                          final amountMinor = CurrencyFormatter.parseMinorUnits(
                            amountController.text,
                          )!;
                          final bill = Bill(
                            id: existing?.id ?? 'bill_${_uuid.v4()}',
                            name: nameController.text.trim(),
                            billerKey: billerKey,
                            category: category,
                            amountMinor: amountMinor,
                            dueDayOfMonth: nextDueDate.day,
                            nextDueDate: DateTime(
                              nextDueDate.year,
                              nextDueDate.month,
                              nextDueDate.day,
                            ),
                            defaultAccountId: accountId,
                            note: noteController.text.trim(),
                            isActive: existing?.isActive ?? true,
                            lastPaidDate: existing?.lastPaidDate,
                            lastPaidAmountMinor: existing?.lastPaidAmountMinor,
                          );
                          Navigator.pop(sheetCtx);
                          await appState.saveBill(bill);
                        },
                        child: const Text('Save Bill'),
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

    nameController.dispose();
    amountController.dispose();
    noteController.dispose();
  }

  Future<void> _showPayBillSheet(
    BuildContext context,
    AppState appState,
    Bill bill,
  ) async {
    final amountController = TextEditingController(
      text: CurrencyFormatter.toEditableDecimal(bill.amountMinor),
    );
    final noteController = TextEditingController();
    final accounts = appState.accounts;
    String? accountId =
        accounts.any((a) => a.account.id == bill.defaultAccountId)
        ? bill.defaultAccountId
        : (accounts.isNotEmpty ? accounts.first.account.id : null);
    var logAsExpense = true;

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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    'Mark "${bill.name}" Paid',
                    style: Theme.of(ctx).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: amountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                    ],
                    decoration: InputDecoration(
                      labelText: 'Exact Amount Paid',
                      prefixText: '${appState.settings.currencySymbol} ',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    initialValue: accountId,
                    decoration: const InputDecoration(
                      labelText: 'Pay From Wallet',
                    ),
                    items: accounts
                        .map(
                          (a) => DropdownMenuItem<String?>(
                            value: a.account.id,
                            child: Row(
                              children: <Widget>[
                                AccountAvatar(account: a.account, size: 22),
                                const SizedBox(width: 8),
                                Text(a.account.name),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setSheetState(() => accountId = v),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Also log as Expense'),
                    subtitle: const Text(
                      'Deducts from wallet under "Bills & Utilities"',
                    ),
                    value: logAsExpense,
                    onChanged: (v) => setSheetState(() => logAsExpense = v),
                  ),
                  TextField(
                    controller: noteController,
                    decoration: const InputDecoration(
                      labelText: 'Reference / Note (optional)',
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () async {
                      final paidMinor = CurrencyFormatter.parseMinorUnits(
                        amountController.text,
                      );
                      if (paidMinor == null) return;
                      Navigator.pop(sheetCtx);
                      await appState.markBillPaid(
                        bill: bill,
                        paidAmountMinor: paidMinor,
                        date: DateTime.now(),
                        accountId: accountId,
                        logAsExpense: logAsExpense,
                        note: noteController.text.trim(),
                      );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '"${bill.name}" marked paid & moved to next month.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Confirm Paid'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    amountController.dispose();
    noteController.dispose();
  }
}

class _BillCard extends StatelessWidget {
  const _BillCard({
    required this.bill,
    required this.symbol,
    required this.colors,
    required this.isOverdue,
    required this.isDueThisPayday,
    required this.onMarkPaid,
    required this.onEdit,
  });

  final Bill bill;
  final String symbol;
  final FinanceColors colors;
  final bool isOverdue;
  final bool isDueThisPayday;
  final VoidCallback onMarkPaid;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColor = isOverdue
        ? colors.exceeded
        : isDueThisPayday
        ? colors.warning
        : theme.colorScheme.primary;
    final statusLabel = isOverdue
        ? 'Overdue'
        : isDueThisPayday
        ? 'Due this payday'
        : 'Due ${DateFormat('MMM d').format(bill.nextDueDate)}';

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  BillBrandBadge(bill: bill, size: 42),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          bill.name,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          bill.category.label,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Text(
                        CurrencyFormatter.format(
                          bill.amountMinor,
                          symbol: symbol,
                        ),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          statusLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: statusColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const Divider(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Expanded(
                    child: Text(
                      bill.lastPaidDate != null
                          ? 'Last paid ${DateFormat('MMM d').format(bill.lastPaidDate!)} '
                                '(${CurrencyFormatter.format(bill.lastPaidAmountMinor ?? bill.amountMinor, symbol: symbol)})'
                          : 'Due: ${DateFormat('MMM d, y').format(bill.nextDueDate)}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  FilledButton.tonal(
                    onPressed: onMarkPaid,
                    child: const Text('Mark Paid'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Brand badge for a [BillerPreset].
class BillerPresetBadge extends StatelessWidget {
  const BillerPresetBadge({super.key, required this.preset, this.size = 40});

  final BillerPreset preset;
  final double size;

  @override
  Widget build(BuildContext context) {
    final primary = Color(preset.primaryColor);
    final accent = Color(preset.accentColor);
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: primary,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: size * 0.14,
            child: ColoredBox(color: accent),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: size * 0.08),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                preset.shortMark,
                maxLines: 1,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: size * 0.30,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Brand badge or category icon badge for a [Bill].
class BillBrandBadge extends StatelessWidget {
  const BillBrandBadge({super.key, required this.bill, this.size = 40});

  final Bill bill;
  final double size;

  @override
  Widget build(BuildContext context) {
    final preset = PhBillerCatalog.byKey(bill.billerKey);
    if (preset != null) {
      return BillerPresetBadge(preset: preset, size: size);
    }
    final color = Color(bill.category.defaultColor);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Icon(bill.category.icon, color: color, size: size * 0.54),
    );
  }
}

class _BillPickerResult {
  const _BillPickerResult({this.preset, this.custom = false});

  final BillerPreset? preset;
  final bool custom;
}
