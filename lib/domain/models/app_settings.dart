import 'package:material_ui/material_ui.dart';

/// How budget and cash-flow periods are divided.
enum BudgetCycleType {
  semiMonthly('semi_monthly', 'Semi-monthly (Paydays)'),
  monthly('monthly', 'Monthly (Custom Start Day)'),
  calendarMonth('calendar_month', 'Calendar Month (1st – End)');

  const BudgetCycleType(this.storageKey, this.label);

  final String storageKey;
  final String label;

  static BudgetCycleType fromStorageKey(String key) {
    return BudgetCycleType.values.firstWhere(
      (value) => value.storageKey == key,
      orElse: () => BudgetCycleType.semiMonthly,
    );
  }
}

/// Currency preset option shown in Settings.
class CurrencyPreset {
  const CurrencyPreset({
    required this.code,
    required this.symbol,
    required this.name,
  });

  final String code;
  final String symbol;
  final String name;
}

/// User-configurable application settings stored in SQLite.
class AppSettings {
  const AppSettings({
    this.currencyCode = 'PHP',
    this.currencySymbol = '₱',
    this.themeMode = ThemeMode.system,
    this.cycleType = BudgetCycleType.semiMonthly,
    this.payday1 = 15,
    this.payday2 = 30,
    this.monthStartDay = 1,
  });

  final String currencyCode;
  final String currencySymbol;
  final ThemeMode themeMode;
  final BudgetCycleType cycleType;
  final int payday1;
  final int payday2;
  final int monthStartDay;

  static const List<CurrencyPreset> presets = <CurrencyPreset>[
    CurrencyPreset(code: 'PHP', symbol: '₱', name: 'Philippine Peso'),
    CurrencyPreset(code: 'USD', symbol: r'$', name: 'US Dollar'),
    CurrencyPreset(code: 'EUR', symbol: '€', name: 'Euro'),
    CurrencyPreset(code: 'GBP', symbol: '£', name: 'British Pound'),
    CurrencyPreset(code: 'JPY', symbol: '¥', name: 'Japanese Yen'),
    CurrencyPreset(code: 'SGD', symbol: r'S$', name: 'Singapore Dollar'),
    CurrencyPreset(code: 'AUD', symbol: r'A$', name: 'Australian Dollar'),
    CurrencyPreset(code: 'CAD', symbol: r'C$', name: 'Canadian Dollar'),
  ];

  AppSettings copyWith({
    String? currencyCode,
    String? currencySymbol,
    ThemeMode? themeMode,
    BudgetCycleType? cycleType,
    int? payday1,
    int? payday2,
    int? monthStartDay,
  }) {
    return AppSettings(
      currencyCode: currencyCode ?? this.currencyCode,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      themeMode: themeMode ?? this.themeMode,
      cycleType: cycleType ?? this.cycleType,
      payday1: payday1 ?? this.payday1,
      payday2: payday2 ?? this.payday2,
      monthStartDay: monthStartDay ?? this.monthStartDay,
    );
  }
}
