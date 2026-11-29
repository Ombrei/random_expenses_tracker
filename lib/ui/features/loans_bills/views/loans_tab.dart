import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../../domain/models/loan.dart';
import '../../../core/app_state.dart';
import '../../../core/app_theme.dart';
import '../../../core/currency_formatter.dart';
import '../../../core/widgets/account_avatar.dart';

/// Displays tracked Philippine loans (SLoan, GLoan, SPayLater, Home Credit,
/// SSS/Pag-IBIG, Custom Loans) with progress bars, one-tap Pay, and history.
class LoansTab extends StatelessWidget {
  const LoansTab({super.key});

  static const Uuid _uuid = Uuid();

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final theme = Theme.of(context);
    final colors = theme.extension<FinanceColors>() ?? FinanceColors.light;
    final symbol = appState.settings.currencySymbol;
    final active = appState.activeLoans;
    final paidOff = appState.loans.where((l) => l.isPaidOff).toList();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add_loan_fab',
        onPressed: () => _showLoanProviderPicker(context, appState),
        icon: const Icon(Icons.add),
        label: const Text('Add Loan'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: <Widget>[
          Card(
            color: theme.colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Total Remaining Debt (${active.length} active)',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    CurrencyFormatter.format(
                      appState.totalRemainingDebtMinor,
                      symbol: symbol,
                    ),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Due this payday: ${CurrencyFormatter.format(appState.dueThisPeriodLoansMinor, symbol: symbol)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer.withValues(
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
          if (active.isEmpty && paidOff.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: <Widget>[
                    Icon(
                      Icons.request_quote_outlined,
                      size: 46,
                      color: theme.colorScheme.outline,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'No loans tracked yet',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Track SLoan, GLoan, SPayLater, GCredit, Maya Credit, BillEase, Home Credit, SSS/Pag-IBIG, or any custom loan.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else ...<Widget>[
            for (final loan in active)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _LoanCard(
                  loan: loan,
                  symbol: symbol,
                  colors: colors,
                  isOverdue: DateTime(
                    loan.nextDueDate.year,
                    loan.nextDueDate.month,
                    loan.nextDueDate.day,
                  ).isBefore(today),
                  isDueThisPayday: loan.nextDueDate.isBefore(
                    appState.selectedPeriod.exclusiveEnd,
                  ),
                  onPay: () => _showPayDialog(context, appState, loan),
                  onHistory: () => _showHistorySheet(context, appState, loan),
                  onEdit: () =>
                      _showLoanForm(context, appState, existing: loan),
                ),
              ),
            if (paidOff.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                'Paid Off (${paidOff.length})',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              for (final loan in paidOff)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      leading: LoanBrandBadge(loan: loan, size: 40),
                      title: Text(loan.name),
                      subtitle: Text(
                        '${loan.providerName} • Paid ${CurrencyFormatter.format(loan.paidMinor, symbol: symbol)}',
                      ),
                      trailing: Icon(
                        Icons.check_circle_rounded,
                        color: colors.income,
                      ),
                      onTap: () => _showHistorySheet(context, appState, loan),
                    ),
                  ),
                ),
            ],
          ],
        ],
      ),
    );
  }

  Future<void> _showLoanProviderPicker(
    BuildContext context,
    AppState appState,
  ) async {
    var search = '';
    final selection = await showModalBottomSheet<_LoanPickerResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetCtx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.84,
          minChildSize: 0.5,
          maxChildSize: 0.94,
          expand: false,
          builder: (ctx, scrollController) {
            return StatefulBuilder(
              builder: (ctx, setSheetState) {
                final q = search.trim().toLowerCase();
                final filtered = q.isEmpty
                    ? PhLoanCatalog.all
                    : PhLoanCatalog.all
                          .where(
                            (p) =>
                                p.name.toLowerCase().contains(q) ||
                                p.subtitle.toLowerCase().contains(q),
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
                            'Choose Loan Provider',
                            style: Theme.of(ctx).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            decoration: const InputDecoration(
                              hintText: 'Search SLoan, GLoan, SPayLater, BillEase, SSS...',
                              prefixIcon: Icon(Icons.search_rounded),
                            ),
                            onChanged: (val) =>
                                setSheetState(() => search = val),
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
                                  Icons.edit_note_rounded,
                                  color: Theme.of(ctx)
                                      .colorScheme
                                      .onPrimaryContainer,
                                ),
                              ),
                              title: const Text(
                                'Custom Loan',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              subtitle: const Text(
                                'Family, cooperative, car/motor, or any custom lender',
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => Navigator.pop(
                                sheetCtx,
                                const _LoanPickerResult(custom: true),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          for (final group
                              in LoanPresetGroup.values) ...<Widget>[
                            if (filtered.any(
                              (p) => p.group == group,
                            )) ...<Widget>[
                              Padding(
                                padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
                                child: Text(
                                  group.label,
                                  style: Theme.of(ctx).textTheme.labelLarge
                                      ?.copyWith(
                                        color: Theme.of(ctx)
                                            .colorScheme
                                            .primary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ),
                              Card(
                                child: Column(
                                  children: <Widget>[
                                    for (final preset in filtered.where(
                                      (p) => p.group == group,
                                    ))
                                      ListTile(
                                        leading: LoanPresetBadge(
                                          preset: preset,
                                          size: 40,
                                        ),
                                        title: Text(
                                          preset.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        subtitle: Text(preset.subtitle),
                                        trailing: const Icon(
                                          Icons.add_circle_outline_rounded,
                                        ),
                                        onTap: () => Navigator.pop(
                                          sheetCtx,
                                          _LoanPickerResult(preset: preset),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                          ],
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

    if (selection == null || !context.mounted) return;
    await _showLoanForm(context, appState, preset: selection.preset);
  }

  Future<void> _showLoanForm(
    BuildContext context,
    AppState appState, {
    Loan? existing,
    LoanProviderPreset? preset,
  }) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(
      text: existing?.name ?? preset?.name ?? '',
    );
    final providerController = TextEditingController(
      text: existing?.providerName ?? preset?.name ?? '',
    );
    final totalController = TextEditingController(
      text: existing != null
          ? CurrencyFormatter.toEditableDecimal(existing.totalPayableMinor)
          : '',
    );
    final paidController = TextEditingController(
      text: existing != null
          ? CurrencyFormatter.toEditableDecimal(existing.paidMinor)
          : '0',
    );
    final installmentController = TextEditingController(
      text: existing != null
          ? CurrencyFormatter.toEditableDecimal(existing.installmentMinor)
          : '',
    );
    final totalTermsController = TextEditingController(
      text: existing?.totalInstallments?.toString() ?? '',
    );
    final noteController = TextEditingController(text: existing?.note ?? '');

    var loanType = existing?.loanType ?? preset?.loanType ?? LoanType.personal;
    final providerKey = existing?.providerKey ?? preset?.key;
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
            final symbol = appState.settings.currencySymbol;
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
                            LoanPresetBadge(preset: preset, size: 36),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            child: Text(
                              existing == null ? 'Add Loan' : 'Edit Loan',
                              style: Theme.of(ctx).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          if (existing != null)
                            IconButton(
                              tooltip: 'Delete loan',
                              onPressed: () async {
                                Navigator.pop(sheetCtx);
                                await appState.deleteLoan(existing.id);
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
                          labelText: 'Loan Label *',
                          hintText: 'e.g., SLoan - Phone, GLoan, Home Credit',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter a loan name'
                            : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: providerController,
                        decoration: const InputDecoration(
                          labelText: 'Lender / Provider *',
                          hintText: 'e.g., SLoan, GLoan, Tita Maria, Coop',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter lender/provider name'
                            : null,
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<LoanType>(
                        initialValue: loanType,
                        decoration: const InputDecoration(labelText: 'Type'),
                        items: LoanType.values
                            .map(
                              (t) => DropdownMenuItem<LoanType>(
                                value: t,
                                child: Text(t.label),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setSheetState(() => loanType = v);
                        },
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: TextFormField(
                              controller: totalController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              inputFormatters: <TextInputFormatter>[
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[0-9.,]'),
                                ),
                              ],
                              decoration: InputDecoration(
                                labelText: 'Total Payable *',
                                prefixText: '$symbol ',
                              ),
                              validator: (v) =>
                                  (v == null ||
                                      CurrencyFormatter.parseMinorUnits(v) ==
                                          null)
                                  ? 'Required'
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: installmentController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              inputFormatters: <TextInputFormatter>[
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[0-9.,]'),
                                ),
                              ],
                              decoration: InputDecoration(
                                labelText: 'Monthly Due *',
                                prefixText: '$symbol ',
                              ),
                              validator: (v) =>
                                  (v == null ||
                                      CurrencyFormatter.parseMinorUnits(v) ==
                                          null)
                                  ? 'Required'
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: TextFormField(
                              controller: paidController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              inputFormatters: <TextInputFormatter>[
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[0-9.,]'),
                                ),
                              ],
                              decoration: InputDecoration(
                                labelText: 'Already Paid',
                                prefixText: '$symbol ',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: totalTermsController,
                              keyboardType: TextInputType.number,
                              inputFormatters: <TextInputFormatter>[
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: const InputDecoration(
                                labelText: 'Total Months (opt)',
                                hintText: 'e.g., 6 or 12',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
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
                          labelText: 'Note (optional)',
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () async {
                          if (!formKey.currentState!.validate()) return;
                          final totalMinor = CurrencyFormatter.parseMinorUnits(
                            totalController.text,
                          )!;
                          final installmentMinor =
                              CurrencyFormatter.parseMinorUnits(
                                installmentController.text,
                              )!;
                          final paidMinor =
                              CurrencyFormatter.parseMinorUnits(
                                paidController.text,
                                allowZero: true,
                              ) ??
                              0;
                          final totalTerms = int.tryParse(
                            totalTermsController.text.trim(),
                          );

                          final loan = Loan(
                            id: existing?.id ?? 'loan_${_uuid.v4()}',
                            name: nameController.text.trim(),
                            providerKey: providerKey,
                            providerName: providerController.text.trim(),
                            loanType: loanType,
                            totalPayableMinor: totalMinor,
                            paidMinor: paidMinor,
                            installmentMinor: installmentMinor,
                            totalInstallments:
                                (totalTerms != null && totalTerms > 0)
                                ? totalTerms
                                : null,
                            paidInstallments: existing?.paidInstallments ?? 0,
                            dueDayOfMonth: nextDueDate.day,
                            nextDueDate: DateTime(
                              nextDueDate.year,
                              nextDueDate.month,
                              nextDueDate.day,
                            ),
                            defaultAccountId: accountId,
                            note: noteController.text.trim(),
                            isPaidOff: paidMinor >= totalMinor,
                            createdAt: existing?.createdAt ?? DateTime.now(),
                          );
                          Navigator.pop(sheetCtx);
                          await appState.saveLoan(loan);
                        },
                        child: const Text('Save Loan'),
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
    providerController.dispose();
    totalController.dispose();
    paidController.dispose();
    installmentController.dispose();
    totalTermsController.dispose();
    noteController.dispose();
  }

  Future<void> _showPayDialog(
    BuildContext context,
    AppState appState,
    Loan loan,
  ) async {
    final defaultPay = loan.remainingMinor < loan.installmentMinor
        ? loan.remainingMinor
        : loan.installmentMinor;
    final amountController = TextEditingController(
      text: CurrencyFormatter.toEditableDecimal(defaultPay),
    );
    final noteController = TextEditingController();
    final accounts = appState.accounts;
    String? accountId =
        accounts.any((a) => a.account.id == loan.defaultAccountId)
        ? loan.defaultAccountId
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
                    'Pay ${loan.name}',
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
                      labelText: 'Payment Amount',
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
                      'Deducts from wallet balance under "Loans & Debt"',
                    ),
                    value: logAsExpense,
                    onChanged: (v) => setSheetState(() => logAsExpense = v),
                  ),
                  TextField(
                    controller: noteController,
                    decoration: const InputDecoration(
                      labelText: 'Note (optional)',
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () async {
                      final amountMinor = CurrencyFormatter.parseMinorUnits(
                        amountController.text,
                      );
                      if (amountMinor == null) return;
                      Navigator.pop(sheetCtx);
                      await appState.recordLoanPayment(
                        loan: loan,
                        amountMinor: amountMinor,
                        date: DateTime.now(),
                        accountId: accountId,
                        logAsExpense: logAsExpense,
                        note: noteController.text.trim(),
                      );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Recorded payment for "${loan.name}".'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Confirm Payment'),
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

  Future<void> _showHistorySheet(
    BuildContext context,
    AppState appState,
    Loan loan,
  ) async {
    final payments = await appState.getLoanPayments(loan.id);
    if (!context.mounted) return;
    final symbol = appState.settings.currencySymbol;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetCtx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                '${loan.name} — Payment History',
                style: Theme.of(sheetCtx).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              if (payments.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    'No payments recorded yet.',
                    textAlign: TextAlign.center,
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 320),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: payments.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final p = payments[i];
                      final acc = p.accountId == null
                          ? null
                          : appState.accountById(p.accountId!);
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          CurrencyFormatter.format(
                            p.amountMinor,
                            symbol: symbol,
                          ),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${DateFormat('MMM d, y').format(p.date)}'
                          '${acc != null ? ' • ${acc.name}' : ''}'
                          '${p.note.isNotEmpty ? ' • ${p.note}' : ''}',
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
}

class _LoanCard extends StatelessWidget {
  const _LoanCard({
    required this.loan,
    required this.symbol,
    required this.colors,
    required this.isOverdue,
    required this.isDueThisPayday,
    required this.onPay,
    required this.onHistory,
    required this.onEdit,
  });

  final Loan loan;
  final String symbol;
  final FinanceColors colors;
  final bool isOverdue;
  final bool isDueThisPayday;
  final VoidCallback onPay;
  final VoidCallback onHistory;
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
        : 'Due ${DateFormat('MMM d').format(loan.nextDueDate)}';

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
                  LoanBrandBadge(loan: loan, size: 42),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          loan.name,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${loan.providerName} • ${loan.loanType.label}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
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
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: loan.progressRatio,
                  minHeight: 7,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    'Remaining: ${CurrencyFormatter.format(loan.remainingMinor, symbol: symbol)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    loan.totalInstallments != null
                        ? '${loan.paidInstallments}/${loan.totalInstallments} mos • '
                              '${CurrencyFormatter.format(loan.installmentMinor, symbol: symbol)}/mo'
                        : '${CurrencyFormatter.format(loan.installmentMinor, symbol: symbol)}/due',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const Divider(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    'Due: ${DateFormat('MMM d, y').format(loan.nextDueDate)}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      TextButton(
                        onPressed: onHistory,
                        child: const Text('History'),
                      ),
                      FilledButton.tonal(
                        onPressed: onPay,
                        child: const Text('Pay'),
                      ),
                    ],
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

/// Renders a crisp brand badge for a [LoanProviderPreset].
class LoanPresetBadge extends StatelessWidget {
  const LoanPresetBadge({super.key, required this.preset, this.size = 40});

  final LoanProviderPreset preset;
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
                  color: Color(preset.textColor),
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

/// Renders a [Loan]'s preset badge or a clean icon badge for custom loans.
class LoanBrandBadge extends StatelessWidget {
  const LoanBrandBadge({super.key, required this.loan, this.size = 40});

  final Loan loan;
  final double size;

  @override
  Widget build(BuildContext context) {
    final preset = PhLoanCatalog.byKey(loan.providerKey);
    if (preset != null) {
      return LoanPresetBadge(preset: preset, size: size);
    }
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: primary.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Icon(
        Icons.request_quote_outlined,
        color: primary,
        size: size * 0.54,
      ),
    );
  }
}

class _LoanPickerResult {
  const _LoanPickerResult({this.preset, this.custom = false});

  final LoanProviderPreset? preset;
  final bool custom;
}
