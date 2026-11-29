import 'account.dart';

/// Grouping shown in the Add Wallet preset picker.
enum BankPresetGroup {
  traditionalBank('Philippine Banks'),
  digitalBank('Digital Banks'),
  eWallet('E-Wallets');

  const BankPresetGroup(this.label);
  final String label;
}

/// Preset metadata for a Philippine bank or e-wallet brand.
class BankPreset {
  const BankPreset({
    required this.key,
    required this.name,
    required this.fullName,
    required this.shortMark,
    required this.group,
    required this.accountType,
    required this.primaryColor,
    required this.accentColor,
    this.textColor = 0xFFFFFFFF,
  });

  final String key;
  final String name;
  final String fullName;
  final String shortMark;
  final BankPresetGroup group;
  final AccountType accountType;
  final int primaryColor;
  final int accentColor;
  final int textColor;
}

/// Curated catalog of major viable banks, BSP-licensed digital banks, and
/// e-wallets in the Philippines.
class PhBankCatalog {
  const PhBankCatalog._();

  static const List<BankPreset> all = <BankPreset>[
    // Major Traditional / Universal Banks
    BankPreset(
      key: 'bpi',
      name: 'BPI',
      fullName: 'Bank of the Philippine Islands',
      shortMark: 'BPI',
      group: BankPresetGroup.traditionalBank,
      accountType: AccountType.bank,
      primaryColor: 0xFFB11116,
      accentColor: 0xFFD4AF37,
    ),
    BankPreset(
      key: 'unionbank',
      name: 'UnionBank',
      fullName: 'UnionBank of the Philippines',
      shortMark: 'UB',
      group: BankPresetGroup.traditionalBank,
      accountType: AccountType.bank,
      primaryColor: 0xFFF37021,
      accentColor: 0xFF1F2937,
    ),
    BankPreset(
      key: 'bdo',
      name: 'BDO',
      fullName: 'BDO Unibank',
      shortMark: 'BDO',
      group: BankPresetGroup.traditionalBank,
      accountType: AccountType.bank,
      primaryColor: 0xFF0038A8,
      accentColor: 0xFFFCD116,
    ),
    BankPreset(
      key: 'metrobank',
      name: 'Metrobank',
      fullName: 'Metropolitan Bank & Trust Co.',
      shortMark: 'MB',
      group: BankPresetGroup.traditionalBank,
      accountType: AccountType.bank,
      primaryColor: 0xFF0033A0,
      accentColor: 0xFF38BDF8,
    ),
    BankPreset(
      key: 'landbank',
      name: 'LandBank',
      fullName: 'Land Bank of the Philippines',
      shortMark: 'LBP',
      group: BankPresetGroup.traditionalBank,
      accountType: AccountType.bank,
      primaryColor: 0xFF007A33,
      accentColor: 0xFF86EFAC,
    ),
    BankPreset(
      key: 'pnb',
      name: 'PNB',
      fullName: 'Philippine National Bank',
      shortMark: 'PNB',
      group: BankPresetGroup.traditionalBank,
      accountType: AccountType.bank,
      primaryColor: 0xFF003366,
      accentColor: 0xFFF59E0B,
    ),
    BankPreset(
      key: 'security_bank',
      name: 'Security Bank',
      fullName: 'Security Bank Corporation',
      shortMark: 'SB',
      group: BankPresetGroup.traditionalBank,
      accountType: AccountType.bank,
      primaryColor: 0xFF003B71,
      accentColor: 0xFF06B6D4,
    ),
    BankPreset(
      key: 'rcbc',
      name: 'RCBC',
      fullName: 'Rizal Commercial Banking Corp.',
      shortMark: 'RCBC',
      group: BankPresetGroup.traditionalBank,
      accountType: AccountType.bank,
      primaryColor: 0xFF0054A6,
      accentColor: 0xFF60A5FA,
    ),
    BankPreset(
      key: 'chinabank',
      name: 'China Bank',
      fullName: 'China Banking Corporation',
      shortMark: 'CBC',
      group: BankPresetGroup.traditionalBank,
      accountType: AccountType.bank,
      primaryColor: 0xFFC8102E,
      accentColor: 0xFFFDE047,
    ),
    BankPreset(
      key: 'eastwest',
      name: 'EastWest',
      fullName: 'EastWest Bank',
      shortMark: 'EW',
      group: BankPresetGroup.traditionalBank,
      accountType: AccountType.bank,
      primaryColor: 0xFF6A1B9A,
      accentColor: 0xFFF472B6,
    ),
    BankPreset(
      key: 'psbank',
      name: 'PSBank',
      fullName: 'Philippine Savings Bank',
      shortMark: 'PSB',
      group: BankPresetGroup.traditionalBank,
      accountType: AccountType.bank,
      primaryColor: 0xFF0047AB,
      accentColor: 0xFF93C5FD,
    ),
    BankPreset(
      key: 'aub',
      name: 'AUB',
      fullName: 'Asia United Bank',
      shortMark: 'AUB',
      group: BankPresetGroup.traditionalBank,
      accountType: AccountType.bank,
      primaryColor: 0xFFB71C1C,
      accentColor: 0xFFFBBF24,
    ),
    BankPreset(
      key: 'dbp',
      name: 'DBP',
      fullName: 'Development Bank of the Philippines',
      shortMark: 'DBP',
      group: BankPresetGroup.traditionalBank,
      accountType: AccountType.bank,
      primaryColor: 0xFF004B87,
      accentColor: 0xFF34D399,
    ),

    // BSP-Licensed Digital Banks
    BankPreset(
      key: 'maribank',
      name: 'MariBank',
      fullName: 'MariBank Philippines (formerly SeaBank)',
      shortMark: 'M',
      group: BankPresetGroup.digitalBank,
      accountType: AccountType.bank,
      primaryColor: 0xFFF4511E,
      accentColor: 0xFFFFD54F,
    ),
    BankPreset(
      key: 'gotyme',
      name: 'GoTyme Bank',
      fullName: 'GoTyme Bank Corporation',
      shortMark: 'GT',
      group: BankPresetGroup.digitalBank,
      accountType: AccountType.bank,
      primaryColor: 0xFF0B1F3A,
      accentColor: 0xFF00E5FF,
    ),
    BankPreset(
      key: 'maya_bank',
      name: 'Maya Bank',
      fullName: 'Maya Bank Savings',
      shortMark: 'maya',
      group: BankPresetGroup.digitalBank,
      accountType: AccountType.bank,
      primaryColor: 0xFF111827,
      accentColor: 0xFF00E676,
      textColor: 0xFF00E676,
    ),
    BankPreset(
      key: 'cimb',
      name: 'CIMB Bank',
      fullName: 'CIMB Bank Philippines',
      shortMark: 'CIMB',
      group: BankPresetGroup.digitalBank,
      accountType: AccountType.bank,
      primaryColor: 0xFFD50000,
      accentColor: 0xFFFFFFFF,
    ),
    BankPreset(
      key: 'tonik',
      name: 'Tonik',
      fullName: 'Tonik Digital Bank',
      shortMark: 'TNK',
      group: BankPresetGroup.digitalBank,
      accountType: AccountType.bank,
      primaryColor: 0xFF6D28D9,
      accentColor: 0xFF38BDF8,
    ),
    BankPreset(
      key: 'uno_bank',
      name: 'UNO Bank',
      fullName: 'UNO Digital Bank',
      shortMark: 'UNO',
      group: BankPresetGroup.digitalBank,
      accountType: AccountType.bank,
      primaryColor: 0xFFEA580C,
      accentColor: 0xFF1E293B,
    ),
    BankPreset(
      key: 'ownbank',
      name: 'OwnBank',
      fullName: 'OwnBank Rural Digital Bank',
      shortMark: 'OWN',
      group: BankPresetGroup.digitalBank,
      accountType: AccountType.bank,
      primaryColor: 0xFF1E40AF,
      accentColor: 0xFF93C5FD,
    ),
    BankPreset(
      key: 'netbank',
      name: 'Netbank',
      fullName: 'Netbank Mobile',
      shortMark: 'NET',
      group: BankPresetGroup.digitalBank,
      accountType: AccountType.bank,
      primaryColor: 0xFF0D9488,
      accentColor: 0xFFCCFBF1,
    ),
    BankPreset(
      key: 'ofbank',
      name: 'OFBank',
      fullName: 'Overseas Filipino Bank',
      shortMark: 'OFB',
      group: BankPresetGroup.digitalBank,
      accountType: AccountType.bank,
      primaryColor: 0xFF15803D,
      accentColor: 0xFFFDE047,
    ),

    // Major Philippine E-Wallets
    BankPreset(
      key: 'gcash',
      name: 'GCash',
      fullName: 'GCash E-Wallet',
      shortMark: 'G',
      group: BankPresetGroup.eWallet,
      accountType: AccountType.eWallet,
      primaryColor: 0xFF007DFE,
      accentColor: 0xFFBFDBFE,
    ),
    BankPreset(
      key: 'maya',
      name: 'Maya',
      fullName: 'Maya E-Wallet',
      shortMark: 'maya',
      group: BankPresetGroup.eWallet,
      accountType: AccountType.eWallet,
      primaryColor: 0xFF00C853,
      accentColor: 0xFF111827,
      textColor: 0xFF111827,
    ),
    BankPreset(
      key: 'shopeepay',
      name: 'ShopeePay',
      fullName: 'ShopeePay Wallet',
      shortMark: 'SPay',
      group: BankPresetGroup.eWallet,
      accountType: AccountType.eWallet,
      primaryColor: 0xFFEE4D2D,
      accentColor: 0xFFFED7AA,
    ),
    BankPreset(
      key: 'grabpay',
      name: 'GrabPay',
      fullName: 'GrabPay Wallet',
      shortMark: 'Grab',
      group: BankPresetGroup.eWallet,
      accountType: AccountType.eWallet,
      primaryColor: 0xFF00B14F,
      accentColor: 0xFFD1FAE5,
    ),
    BankPreset(
      key: 'coins_ph',
      name: 'Coins.ph',
      fullName: 'Coins.ph Wallet',
      shortMark: 'COINS',
      group: BankPresetGroup.eWallet,
      accountType: AccountType.eWallet,
      primaryColor: 0xFF1D4ED8,
      accentColor: 0xFF60A5FA,
    ),
  ];

  static final Map<String, BankPreset> _byKey = <String, BankPreset>{
    for (final preset in all) preset.key: preset,
  };

  static BankPreset? byKey(String? key) {
    if (key == null) return null;
    return _byKey[key];
  }
}
