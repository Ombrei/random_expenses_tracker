/// SQLite table and column names.
class DbTables {
  const DbTables._();

  static const String accounts = 'accounts';
  static const String categories = 'categories';
  static const String tags = 'tags';
  static const String transactions = 'transactions';
  static const String transactionTags = 'transaction_tags';
  static const String budgets = 'budgets';
  static const String recurringRules = 'recurring_rules';
  static const String loans = 'loans';
  static const String loanPayments = 'loan_payments';
  static const String bills = 'bills';
  static const String appSettings = 'app_settings';
}

class DbSettingsKeys {
  const DbSettingsKeys._();

  static const String currencyCode = 'currency_code';
  static const String currencySymbol = 'currency_symbol';
  static const String themeMode = 'theme_mode';
  static const String cycleType = 'cycle_type';
  static const String payday1 = 'payday_1';
  static const String payday2 = 'payday_2';
  static const String monthStartDay = 'month_start_day';
}
