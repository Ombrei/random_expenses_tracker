import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../../domain/models/category.dart';
import '../../../../domain/models/finance_transaction.dart';
import '../../../core/app_state.dart';
import '../../../core/currency_formatter.dart';
import '../../../core/icon_catalog.dart';
import '../../../core/widgets/account_avatar.dart';

/// Fast Quick-Add / Edit modal bottom sheet for expenses, income, and transfers.
class TransactionFormSheet extends StatefulWidget {
  const TransactionFormSheet({
    super.key,
    this.existing,
    this.initialType = TransactionType.expense,
  });

  final FinanceTransaction? existing;
  final TransactionType initialType;

  static Future<void> show(
    BuildContext context, {
    FinanceTransaction? existing,
    TransactionType initialType = TransactionType.expense,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) =>
          TransactionFormSheet(existing: existing, initialType: initialType),
    );
  }

  @override
  State<TransactionFormSheet> createState() => _TransactionFormSheetState();
}

class _TransactionFormSheetState extends State<TransactionFormSheet> {
  static const Uuid _uuid = Uuid();

  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  late TransactionType _type;
  late String? _accountId;
  late String? _toAccountId;
  late String? _categoryId;
  late DateTime _selectedDate;
  late Set<String> _selectedTagIds;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final appState = context.read<AppState>();
    final existing = widget.existing;
    final activeAccounts = appState.accounts;

    if (existing != null) {
      _type = existing.type;
      _amountController.text = CurrencyFormatter.toEditableDecimal(
        existing.amountMinor,
      );
      _noteController.text = existing.note;
      _accountId = existing.accountId;
      _toAccountId = existing.toAccountId;
      _categoryId = existing.categoryId;
      _selectedDate = existing.date;
      _selectedTagIds = existing.tagIds.toSet();
    } else {
      _type = widget.initialType;
      _accountId = activeAccounts.isNotEmpty
          ? activeAccounts.first.account.id
          : null;
      _toAccountId = activeAccounts.length > 1
          ? activeAccounts[1].account.id
          : null;
      _categoryId = _defaultCategoryId(appState, _type);
      _selectedDate = DateTime.now();
      _selectedTagIds = <String>{};
    }
  }

  String? _defaultCategoryId(AppState appState, TransactionType type) {
    if (type == TransactionType.transfer) return null;
    final catType = type == TransactionType.income
        ? CategoryType.income
        : CategoryType.expense;
    final matching = appState.categories
        .where((c) => c.type == catType)
        .toList();
    return matching.isNotEmpty ? matching.first.id : null;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2015),
      lastDate: DateTime(2100),
    );
    if (pickedDate == null || !mounted) return;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDate),
    );
    if (!mounted) return;
    setState(() {
      _selectedDate = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime?.hour ?? _selectedDate.hour,
        pickedTime?.minute ?? _selectedDate.minute,
      );
    });
  }

  Future<void> _promptNewTag(AppState appState) async {
    final controller = TextEditingController();
    final createdName = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('New Tag'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Tag name',
            hintText: 'e.g., coffee, grab, bills',
          ),
          textInputAction: TextInputAction.done,
          onSubmitted: (val) => Navigator.pop(dialogCtx, val),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogCtx, controller.text),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (createdName == null || createdName.trim().isEmpty) return;
    final color = IconCatalog
        .paletteColors[appState.tags.length % IconCatalog.paletteColors.length];
    final tag = await appState.createTag(createdName.trim(), color);
    if (!mounted) return;
    setState(() {
      _selectedTagIds.add(tag.id);
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_accountId == null) return;
    if (_type == TransactionType.transfer &&
        (_toAccountId == null || _toAccountId == _accountId)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Choose two different accounts for a transfer.'),
        ),
      );
      return;
    }

    final amountMinor = CurrencyFormatter.parseMinorUnits(
      _amountController.text,
    );
    if (amountMinor == null) return;

    setState(() => _isSaving = true);
    final appState = context.read<AppState>();
    final now = DateTime.now();

    final tx = FinanceTransaction(
      id: widget.existing?.id ?? 'tx_${_uuid.v4()}',
      type: _type,
      amountMinor: amountMinor,
      accountId: _accountId!,
      toAccountId: _type == TransactionType.transfer ? _toAccountId : null,
      categoryId: _type == TransactionType.transfer ? null : _categoryId,
      date: _selectedDate,
      note: _noteController.text.trim(),
      tagIds: _selectedTagIds.toList(),
      recurringRuleId: widget.existing?.recurringRuleId,
      autoPostBatchId: widget.existing?.autoPostBatchId,
      createdAt: widget.existing?.createdAt ?? now,
    );

    await appState.saveTransaction(tx);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final activeAccounts = appState.accounts;
    final symbol = appState.settings.currencySymbol;

    final filteredCategories = _type == TransactionType.transfer
        ? const <Category>[]
        : appState.categories
              .where(
                (c) =>
                    c.type ==
                    (_type == TransactionType.income
                        ? CategoryType.income
                        : CategoryType.expense),
              )
              .toList();

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, bottomInset + 20),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    widget.existing == null
                        ? 'Log Transaction'
                        : 'Edit Transaction',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (widget.existing != null)
                    IconButton(
                      onPressed: () async {
                        final id = widget.existing!.id;
                        Navigator.of(context).pop();
                        await appState.deleteTransaction(id);
                      },
                      icon: Icon(
                        Icons.delete_outline,
                        color: theme.colorScheme.error,
                      ),
                      tooltip: 'Delete transaction',
                    ),
                ],
              ),
              const SizedBox(height: 12),
              SegmentedButton<TransactionType>(
                segments: const <ButtonSegment<TransactionType>>[
                  ButtonSegment<TransactionType>(
                    value: TransactionType.expense,
                    label: Text('Expense'),
                    icon: Icon(Icons.arrow_upward_rounded, size: 18),
                  ),
                  ButtonSegment<TransactionType>(
                    value: TransactionType.income,
                    label: Text('Income'),
                    icon: Icon(Icons.arrow_downward_rounded, size: 18),
                  ),
                  ButtonSegment<TransactionType>(
                    value: TransactionType.transfer,
                    label: Text('Transfer'),
                    icon: Icon(Icons.swap_horiz_rounded, size: 18),
                  ),
                ],
                selected: <TransactionType>{_type},
                onSelectionChanged: (selection) {
                  final nextType = selection.first;
                  setState(() {
                    _type = nextType;
                    _categoryId = _defaultCategoryId(appState, nextType);
                  });
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                autofocus: widget.existing == null,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                decoration: InputDecoration(
                  labelText: 'Amount',
                  prefixText: '$symbol ',
                  hintText: '0.00',
                ),
                validator: (value) {
                  if (value == null ||
                      CurrencyFormatter.parseMinorUnits(value) == null) {
                    return 'Enter an amount greater than 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue:
                    activeAccounts.any((a) => a.account.id == _accountId)
                    ? _accountId
                    : null,
                decoration: InputDecoration(
                  labelText: _type == TransactionType.transfer
                      ? 'From Account'
                      : 'Account',
                ),
                items: activeAccounts
                    .map(
                      (item) => DropdownMenuItem<String>(
                        value: item.account.id,
                        child: Row(
                          children: <Widget>[
                            AccountAvatar(account: item.account, size: 22),
                            const SizedBox(width: 8),
                            Text(item.account.name),
                          ],
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _accountId = value),
                validator: (v) => v == null ? 'Select an account' : null,
              ),
              if (_type == TransactionType.transfer) ...<Widget>[
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue:
                      activeAccounts.any((a) => a.account.id == _toAccountId)
                      ? _toAccountId
                      : null,
                  decoration: const InputDecoration(labelText: 'To Account'),
                  items: activeAccounts
                      .map(
                        (item) => DropdownMenuItem<String>(
                          value: item.account.id,
                          child: Row(
                            children: <Widget>[
                              AccountAvatar(account: item.account, size: 22),
                              const SizedBox(width: 8),
                              Text(item.account.name),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _toAccountId = value),
                ),
              ],
              if (_type != TransactionType.transfer) ...<Widget>[
                const SizedBox(height: 14),
                Text(
                  'Category',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: filteredCategories.map((cat) {
                    final selected = _categoryId == cat.id;
                    final catColor = Color(cat.colorValue);
                    return ChoiceChip(
                      selected: selected,
                      label: Text(cat.name),
                      avatar: Icon(
                        IconCatalog.byCode(cat.iconCode),
                        size: 16,
                        color: selected ? theme.colorScheme.primary : catColor,
                      ),
                      onSelected: (_) => setState(() => _categoryId = cat.id),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickDateTime,
                      icon: const Icon(Icons.calendar_today_outlined, size: 18),
                      label: Text(
                        DateFormat('EEE, MMM d, y • h:mm a')
                            .format(_selectedDate),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _noteController,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                  hintText: 'Merchant, item, or reminder',
                ),
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    'Tags',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _promptNewTag(appState),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('New Tag'),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: appState.tags.map((tag) {
                  final selected = _selectedTagIds.contains(tag.id);
                  return FilterChip(
                    selected: selected,
                    label: Text('#${tag.name}'),
                    onSelected: (isSelected) {
                      setState(() {
                        if (isSelected) {
                          _selectedTagIds.add(tag.id);
                        } else {
                          _selectedTagIds.remove(tag.id);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _isSaving ? null : _save,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text(
                  _isSaving
                      ? 'Saving...'
                      : (widget.existing == null
                            ? 'Save Transaction'
                            : 'Update Transaction'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
