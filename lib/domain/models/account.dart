/// Supported account / wallet types.
enum AccountType {
  cash('cash', 'Cash'),
  bank('bank', 'Bank Account'),
  eWallet('e_wallet', 'E-Wallet'),
  creditCard('credit_card', 'Credit Card');

  const AccountType(this.storageKey, this.label);

  final String storageKey;
  final String label;

  static AccountType fromStorageKey(String key) {
    return AccountType.values.firstWhere(
      (value) => value.storageKey == key,
      orElse: () => AccountType.cash,
    );
  }
}

/// Immutable financial account or wallet.
class Account {
  const Account({
    required this.id,
    required this.name,
    required this.type,
    required this.initialBalanceMinor,
    required this.iconCode,
    required this.colorValue,
    this.brandKey,
    this.isArchived = false,
    this.sortOrder = 0,
  });

  final String id;
  final String name;
  final AccountType type;
  final int initialBalanceMinor;
  final int iconCode;
  final int colorValue;

  /// Optional preset key (e.g., `'bpi'`, `'unionbank'`, `'maribank'`, `'bdo'`)
  /// used to display the distinctive Philippine bank / e-wallet logo badge.
  final String? brandKey;
  final bool isArchived;
  final int sortOrder;

  Account copyWith({
    String? id,
    String? name,
    AccountType? type,
    int? initialBalanceMinor,
    int? iconCode,
    int? colorValue,
    String? brandKey,
    bool clearBrandKey = false,
    bool? isArchived,
    int? sortOrder,
  }) {
    return Account(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      initialBalanceMinor: initialBalanceMinor ?? this.initialBalanceMinor,
      iconCode: iconCode ?? this.iconCode,
      colorValue: colorValue ?? this.colorValue,
      brandKey: clearBrandKey ? null : (brandKey ?? this.brandKey),
      isArchived: isArchived ?? this.isArchived,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }
}

/// Account paired with its SQL-computed current balance in minor units.
class AccountWithBalance {
  const AccountWithBalance({required this.account, required this.balanceMinor});

  final Account account;
  final int balanceMinor;
}
