import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../domain/models/app_settings.dart';
import '../../../core/app_state.dart';
import '../../../core/currency_formatter.dart';
import '../../accounts/views/accounts_view.dart';
import '../../csv_io/views/csv_io_view.dart';
import '../../loans_bills/views/loans_bills_view.dart';
import '../../recurring/views/recurring_view.dart';
import 'categories_tags_view.dart';

/// Settings and management hub for accounts, recurring rules, payday cycle,
/// currency, theme, categories/tags, and CSV import/export.
class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final settings = appState.settings;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings & Tools')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: <Widget>[
          Text(
            'Manage',
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: <Widget>[
                ListTile(
                  leading: const Icon(Icons.account_balance_wallet_outlined),
                  title: const Text('Accounts & Wallets'),
                  subtitle: Text('${appState.accounts.length} active accounts'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AccountsView(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.request_quote_outlined),
                  title: const Text('Loans Tracker'),
                  subtitle: Text(
                    appState.activeLoans.isEmpty
                        ? 'SLoan, GLoan, SPayLater, custom loans'
                        : '${appState.activeLoans.length} active • '
                              '${CurrencyFormatter.format(appState.totalRemainingDebtMinor, symbol: settings.currencySymbol)} left',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const LoansBillsView(initialTabIndex: 0),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.receipt_long_outlined),
                  title: const Text('Bills Tracker'),
                  subtitle: Text(
                    appState.activeBills.isEmpty
                        ? 'Meralco, Maynilad, PLDT, monthly bills'
                        : '${appState.activeBills.length} bills tracked',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const LoansBillsView(initialTabIndex: 1),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.autorenew_rounded),
                  title: const Text('Recurring & Subscriptions'),
                  subtitle: Text(
                    '${appState.recurringRules.where((r) => r.isActive).length} active schedules',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const RecurringView(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.category_outlined),
                  title: const Text('Categories & Tags'),
                  subtitle: Text(
                    '${appState.categories.length} categories • ${appState.tags.length} tags',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const CategoriesTagsView(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.import_export_rounded),
                  title: const Text('CSV Import & Export'),
                  subtitle: const Text('Backup or import bank statements'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const CsvIoView()),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Payday & Budget Cycle',
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  DropdownButtonFormField<BudgetCycleType>(
                    initialValue: settings.cycleType,
                    decoration: const InputDecoration(labelText: 'Cycle Mode'),
                    items: BudgetCycleType.values
                        .map(
                          (mode) => DropdownMenuItem<BudgetCycleType>(
                            value: mode,
                            child: Text(mode.label),
                          ),
                        )
                        .toList(),
                    onChanged: (mode) {
                      if (mode != null) {
                        appState.updateSettings(
                          settings.copyWith(cycleType: mode),
                        );
                      }
                    },
                  ),
                  if (settings.cycleType ==
                      BudgetCycleType.semiMonthly) ...<Widget>[
                    const SizedBox(height: 12),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            initialValue: settings.payday1,
                            decoration: const InputDecoration(
                              labelText: '1st Payday',
                            ),
                            items: List<DropdownMenuItem<int>>.generate(
                              31,
                              (i) => DropdownMenuItem<int>(
                                value: i + 1,
                                child: Text('Day ${i + 1}'),
                              ),
                            ),
                            onChanged: (day) {
                              if (day != null) {
                                appState.updateSettings(
                                  settings.copyWith(payday1: day),
                                );
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            initialValue: settings.payday2,
                            decoration: const InputDecoration(
                              labelText: '2nd Payday',
                            ),
                            items: List<DropdownMenuItem<int>>.generate(
                              31,
                              (i) => DropdownMenuItem<int>(
                                value: i + 1,
                                child: Text('Day ${i + 1}'),
                              ),
                            ),
                            onChanged: (day) {
                              if (day != null) {
                                appState.updateSettings(
                                  settings.copyWith(payday2: day),
                                );
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (settings.cycleType ==
                      BudgetCycleType.monthly) ...<Widget>[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      initialValue: settings.monthStartDay,
                      decoration: const InputDecoration(
                        labelText: 'Monthly Start Day',
                      ),
                      items: List<DropdownMenuItem<int>>.generate(
                        31,
                        (i) => DropdownMenuItem<int>(
                          value: i + 1,
                          child: Text('Day ${i + 1}'),
                        ),
                      ),
                      onChanged: (day) {
                        if (day != null) {
                          appState.updateSettings(
                            settings.copyWith(monthStartDay: day),
                          );
                        }
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Preferences',
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: <Widget>[
                ListTile(
                  leading: const Icon(Icons.currency_exchange_outlined),
                  title: const Text('Currency'),
                  subtitle: Text(
                    '${settings.currencyCode} (${settings.currencySymbol})',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _pickCurrency(context, appState),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Theme', style: theme.textTheme.titleSmall),
                      const SizedBox(height: 10),
                      SegmentedButton<ThemeMode>(
                        segments: const <ButtonSegment<ThemeMode>>[
                          ButtonSegment<ThemeMode>(
                            value: ThemeMode.system,
                            label: Text('System'),
                            icon: Icon(
                              Icons.brightness_auto_outlined,
                              size: 18,
                            ),
                          ),
                          ButtonSegment<ThemeMode>(
                            value: ThemeMode.light,
                            label: Text('Light'),
                            icon: Icon(Icons.light_mode_outlined, size: 18),
                          ),
                          ButtonSegment<ThemeMode>(
                            value: ThemeMode.dark,
                            label: Text('Dark'),
                            icon: Icon(Icons.dark_mode_outlined, size: 18),
                          ),
                        ],
                        selected: <ThemeMode>{settings.themeMode},
                        onSelectionChanged: (sel) {
                          appState.updateSettings(
                            settings.copyWith(themeMode: sel.first),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickCurrency(BuildContext context, AppState appState) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetCtx) {
        return ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'Select Currency',
                style: Theme.of(sheetCtx).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            for (final preset in AppSettings.presets)
              ListTile(
                leading: CircleAvatar(child: Text(preset.symbol)),
                title: Text('${preset.code} — ${preset.name}'),
                trailing: appState.settings.currencyCode == preset.code
                    ? const Icon(Icons.check_circle)
                    : null,
                onTap: () {
                  Navigator.pop(sheetCtx);
                  appState.updateSettings(
                    appState.settings.copyWith(
                      currencyCode: preset.code,
                      currencySymbol: preset.symbol,
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}
