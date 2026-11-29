import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../../domain/models/account.dart';
import '../../../../domain/models/bank_preset.dart';
import '../../../core/app_state.dart';
import '../../../core/currency_formatter.dart';
import '../../../core/icon_catalog.dart';
import '../../../core/widgets/account_avatar.dart';

/// Manage accounts and wallets, add Philippine bank / e-wallet presets,
/// edit balances, and remove or archive wallets.
class AccountsView extends StatelessWidget {
  const AccountsView({super.key});

  static const Uuid _uuid = Uuid();

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final symbol = appState.settings.currencySymbol;
    final theme = Theme.of(context);
    final activeItems = appState.accounts;
    final archivedItems = appState.allAccounts
        .where((item) => item.account.isArchived)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Accounts & Wallets')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showBankPresetPicker(context, appState),
        icon: const Icon(Icons.add),
        label: const Text('Add Wallet'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: <Widget>[
          Card(
            color: theme.colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Active Net Balance (${activeItems.length} wallets)',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    CurrencyFormatter.format(
                      appState.totalNetWorthMinor,
                      symbol: symbol,
                    ),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          for (final item in activeItems)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
                  leading: AccountAvatar(account: item.account, size: 44),
                  title: Text(
                    item.account.name,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(item.account.type.label),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        CurrencyFormatter.format(
                          item.balanceMinor,
                          symbol: symbol,
                        ),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        tooltip: 'Remove wallet',
                        icon: Icon(
                          Icons.delete_outline,
                          size: 20,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        onPressed: () => _confirmRemoveAccount(
                          context,
                          appState,
                          item.account,
                        ),
                      ),
                    ],
                  ),
                  onTap: () => _showAccountForm(
                    context,
                    appState,
                    existing: item.account,
                  ),
                ),
              ),
            ),
          if (archivedItems.isNotEmpty) ...<Widget>[
            const SizedBox(height: 18),
            Text(
              'Archived Wallets',
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            for (final item in archivedItems)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: Opacity(
                      opacity: 0.6,
                      child: AccountAvatar(account: item.account, size: 40),
                    ),
                    title: Text(item.account.name),
                    subtitle: Text(
                      '${item.account.type.label} • ${CurrencyFormatter.format(item.balanceMinor, symbol: symbol)}',
                    ),
                    trailing: TextButton(
                      onPressed: () =>
                          appState.toggleArchiveAccount(item.account),
                      child: const Text('Restore'),
                    ),
                    onTap: () => _showAccountForm(
                      context,
                      appState,
                      existing: item.account,
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmRemoveAccount(
    BuildContext context,
    AppState appState,
    Account account,
  ) async {
    final refs = await appState.accountReferenceCount(account.id);
    if (!context.mounted) return;

    final willDelete = refs == 0;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(
          willDelete
              ? 'Remove "${account.name}"?'
              : 'Archive "${account.name}"?',
        ),
        content: Text(
          willDelete
              ? 'This wallet has no transactions yet and will be permanently removed.'
              : '"${account.name}" is used by $refs transaction(s) or recurring schedule(s). '
                    'Archiving hides it from active wallets while keeping your history safe. '
                    'You can restore it anytime.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: willDelete
                ? FilledButton.styleFrom(
                    backgroundColor: Theme.of(dialogCtx).colorScheme.error,
                    foregroundColor: Theme.of(dialogCtx).colorScheme.onError,
                  )
                : null,
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: Text(willDelete ? 'Remove' : 'Archive'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    final deleted = await appState.removeAccount(account.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          deleted
              ? 'Removed "${account.name}".'
              : 'Archived "${account.name}" (history preserved).',
        ),
      ),
    );
  }

  Future<void> _showBankPresetPicker(
    BuildContext context,
    AppState appState,
  ) async {
    var search = '';
    final chosen = await showModalBottomSheet<_PickerSelection>(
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
                final query = search.trim().toLowerCase();
                final filtered = query.isEmpty
                    ? PhBankCatalog.all
                    : PhBankCatalog.all
                          .where(
                            (b) =>
                                b.name.toLowerCase().contains(query) ||
                                b.fullName.toLowerCase().contains(query) ||
                                b.shortMark.toLowerCase().contains(query),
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
                            'Add Bank or Wallet',
                            style: Theme.of(ctx).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            decoration: const InputDecoration(
                              hintText:
                                  'Search BPI, BDO, Metrobank, GoTyme, Maya...',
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
                                  Icons.add_card_outlined,
                                  color: Theme.of(ctx)
                                      .colorScheme
                                      .onPrimaryContainer,
                                ),
                              ),
                              title: const Text(
                                'Custom Wallet / Cash / Credit Card',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              subtitle: const Text(
                                'Create any wallet with your own name, icon, and color',
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => Navigator.pop(
                                sheetCtx,
                                const _PickerSelection(custom: true),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          for (final group
                              in BankPresetGroup.values) ...<Widget>[
                            if (filtered.any(
                              (b) => b.group == group,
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
                                      (b) => b.group == group,
                                    ))
                                      ListTile(
                                        leading: BankPresetBadge(
                                          preset: preset,
                                          size: 40,
                                        ),
                                        title: Text(
                                          preset.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        subtitle: Text(preset.fullName),
                                        trailing: const Icon(
                                          Icons.add_circle_outline_rounded,
                                        ),
                                        onTap: () => Navigator.pop(
                                          sheetCtx,
                                          _PickerSelection(preset: preset),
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

    if (chosen == null || !context.mounted) return;
    await _showAccountForm(context, appState, initialPreset: chosen.preset);
  }

  Future<void> _showAccountForm(
    BuildContext context,
    AppState appState, {
    Account? existing,
    BankPreset? initialPreset,
  }) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(
      text: existing?.name ?? initialPreset?.name ?? '',
    );
    final initialController = TextEditingController(
      text: existing != null
          ? CurrencyFormatter.toEditableDecimal(existing.initialBalanceMinor)
          : '0',
    );
    var type = existing?.type ?? initialPreset?.accountType ?? AccountType.bank;
    var brandKey = existing?.brandKey ?? initialPreset?.key;
    var iconCode =
        existing?.iconCode ??
        (type == AccountType.eWallet
            ? Icons.account_balance_wallet_outlined.codePoint
            : type == AccountType.bank
            ? Icons.account_balance_outlined.codePoint
            : IconCatalog.accountIcons.first.codePoint);
    var colorValue =
        existing?.colorValue ??
        initialPreset?.primaryColor ??
        IconCatalog.paletteColors.first;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final inset = MediaQuery.of(ctx).viewInsets.bottom;
            final activePreset = PhBankCatalog.byKey(brandKey);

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
                          if (activePreset != null) ...<Widget>[
                            BankPresetBadge(preset: activePreset, size: 36),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            child: Text(
                              existing == null ? 'New Wallet' : 'Edit Wallet',
                              style: Theme.of(ctx).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          if (existing != null)
                            IconButton(
                              tooltip: 'Remove wallet',
                              onPressed: () async {
                                Navigator.pop(sheetCtx);
                                await _confirmRemoveAccount(
                                  context,
                                  appState,
                                  existing,
                                );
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
                          labelText: 'Wallet / Account Name',
                          hintText: 'e.g., BPI Savings, UnionBank, MariBank',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter a wallet name'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<AccountType>(
                        initialValue: type,
                        decoration: const InputDecoration(labelText: 'Type'),
                        items: AccountType.values
                            .map(
                              (t) => DropdownMenuItem<AccountType>(
                                value: t,
                                child: Text(t.label),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setSheetState(() => type = v);
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: initialController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                        ],
                        decoration: InputDecoration(
                          labelText: 'Opening Balance',
                          prefixText: '${appState.settings.currencySymbol} ',
                        ),
                        validator: (v) {
                          if (v == null ||
                              CurrencyFormatter.parseMinorUnits(
                                    v,
                                    allowZero: true,
                                  ) ==
                                  null) {
                            return 'Enter a valid amount (0 or higher)';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Bank / E-Wallet Logo',
                        style: Theme.of(ctx).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 46,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: <Widget>[
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                selected: brandKey == null,
                                label: const Text('Custom Icon'),
                                onSelected: (_) =>
                                    setSheetState(() => brandKey = null),
                              ),
                            ),
                            for (final preset in PhBankCatalog.all)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  selected: brandKey == preset.key,
                                  avatar: BankPresetBadge(
                                    preset: preset,
                                    size: 22,
                                  ),
                                  label: Text(preset.name),
                                  onSelected: (_) => setSheetState(() {
                                    brandKey = preset.key;
                                    colorValue = preset.primaryColor;
                                    if (nameController.text.trim().isEmpty) {
                                      nameController.text = preset.name;
                                    }
                                  }),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (brandKey == null) ...<Widget>[
                        const SizedBox(height: 14),
                        Text('Icon', style: Theme.of(ctx).textTheme.labelLarge),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: IconCatalog.accountIcons.map((icon) {
                            final selected = iconCode == icon.codePoint;
                            return ChoiceChip(
                              selected: selected,
                              label: Icon(icon, size: 18),
                              onSelected: (_) => setSheetState(
                                () => iconCode = icon.codePoint,
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Color',
                          style: Theme.of(ctx).textTheme.labelLarge,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: IconCatalog.paletteColors.map((c) {
                            final selected = colorValue == c;
                            return GestureDetector(
                              onTap: () => setSheetState(() => colorValue = c),
                              child: CircleAvatar(
                                radius: 15,
                                backgroundColor: Color(c),
                                child: selected
                                    ? const Icon(
                                        Icons.check,
                                        size: 16,
                                        color: Colors.white,
                                      )
                                    : null,
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                      const SizedBox(height: 18),
                      FilledButton(
                        onPressed: () async {
                          if (!formKey.currentState!.validate()) return;
                          final initialMinor =
                              CurrencyFormatter.parseMinorUnits(
                                initialController.text,
                                allowZero: true,
                              ) ??
                              0;
                          final account = Account(
                            id: existing?.id ?? 'acc_${_uuid.v4()}',
                            name: nameController.text.trim(),
                            type: type,
                            initialBalanceMinor: initialMinor,
                            iconCode: iconCode,
                            colorValue: colorValue,
                            brandKey: brandKey,
                            isArchived: existing?.isArchived ?? false,
                            sortOrder:
                                existing?.sortOrder ??
                                appState.allAccounts.length,
                          );
                          Navigator.pop(sheetCtx);
                          await appState.saveAccount(account);
                        },
                        child: const Text('Save Wallet'),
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
    initialController.dispose();
  }
}

class _PickerSelection {
  const _PickerSelection({this.preset, this.custom = false});

  final BankPreset? preset;
  final bool custom;
}
