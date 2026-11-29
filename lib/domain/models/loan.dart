/// High-level category for a loan.
enum LoanType {
  cashLoan('cash_loan', 'Cash Loan'),
  bnpl('bnpl', 'Buy Now, Pay Later'),
  creditLine('credit_line', 'Credit Line'),
  bankLoan('bank_loan', 'Bank Loan'),
  government('government', 'Gov / SSS / Pag-IBIG'),
  personal('personal', 'Personal / Custom');

  const LoanType(this.storageKey, this.label);

  final String storageKey;
  final String label;

  static LoanType fromStorageKey(String key) {
    return LoanType.values.firstWhere(
      (v) => v.storageKey == key,
      orElse: () => LoanType.cashLoan,
    );
  }
}

/// Grouping shown in the Add Loan preset picker.
enum LoanPresetGroup {
  ewalletEcommerce('E-Wallet & E-Commerce Loans'),
  bnplApps('BNPL & Lending Apps'),
  bankGov('Bank & Government Loans');

  const LoanPresetGroup(this.label);
  final String label;
}

/// Preset metadata for popular Philippine loan providers.
class LoanProviderPreset {
  const LoanProviderPreset({
    required this.key,
    required this.name,
    required this.subtitle,
    required this.shortMark,
    required this.group,
    required this.loanType,
    required this.primaryColor,
    required this.accentColor,
    this.textColor = 0xFFFFFFFF,
  });

  final String key;
  final String name;
  final String subtitle;
  final String shortMark;
  final LoanPresetGroup group;
  final LoanType loanType;
  final int primaryColor;
  final int accentColor;
  final int textColor;
}

/// Curated catalog of major Philippine loan & BNPL providers.
class PhLoanCatalog {
  const PhLoanCatalog._();

  static const List<LoanProviderPreset> all = <LoanProviderPreset>[
    // E-Wallet & E-Commerce Loans
    LoanProviderPreset(
      key: 'sloan',
      name: 'SLoan',
      subtitle: 'Shopee Cash Loan',
      shortMark: 'SLoan',
      group: LoanPresetGroup.ewalletEcommerce,
      loanType: LoanType.cashLoan,
      primaryColor: 0xFFEE4D2D,
      accentColor: 0xFFFDE047,
    ),
    LoanProviderPreset(
      key: 'spaylater',
      name: 'SPayLater',
      subtitle: 'Shopee Buy Now, Pay Later',
      shortMark: 'SPay',
      group: LoanPresetGroup.ewalletEcommerce,
      loanType: LoanType.bnpl,
      primaryColor: 0xFFEA580C,
      accentColor: 0xFFFED7AA,
    ),
    LoanProviderPreset(
      key: 'gloan',
      name: 'GLoan',
      subtitle: 'GCash Cash Loan',
      shortMark: 'GLoan',
      group: LoanPresetGroup.ewalletEcommerce,
      loanType: LoanType.cashLoan,
      primaryColor: 0xFF007DFE,
      accentColor: 0xFF93C5FD,
    ),
    LoanProviderPreset(
      key: 'ggives',
      name: 'GGives',
      subtitle: 'GCash Installments',
      shortMark: 'GGiv',
      group: LoanPresetGroup.ewalletEcommerce,
      loanType: LoanType.bnpl,
      primaryColor: 0xFF0284C7,
      accentColor: 0xFFBAE6FD,
    ),
    LoanProviderPreset(
      key: 'gcredit',
      name: 'GCredit',
      subtitle: 'GCash Revolving Credit Line',
      shortMark: 'GCr',
      group: LoanPresetGroup.ewalletEcommerce,
      loanType: LoanType.creditLine,
      primaryColor: 0xFF1D4ED8,
      accentColor: 0xFF60A5FA,
    ),
    LoanProviderPreset(
      key: 'maya_credit',
      name: 'Maya Credit',
      subtitle: 'Maya Easy Credit Line',
      shortMark: 'MCr',
      group: LoanPresetGroup.ewalletEcommerce,
      loanType: LoanType.creditLine,
      primaryColor: 0xFF00C853,
      accentColor: 0xFF111827,
      textColor: 0xFF111827,
    ),
    LoanProviderPreset(
      key: 'maya_loan',
      name: 'Maya Personal Loan',
      subtitle: 'Maya Bank Installment Loan',
      shortMark: 'Maya',
      group: LoanPresetGroup.ewalletEcommerce,
      loanType: LoanType.cashLoan,
      primaryColor: 0xFF111827,
      accentColor: 0xFF00E676,
      textColor: 0xFF00E676,
    ),
    LoanProviderPreset(
      key: 'lazpaylater',
      name: 'LazPayLater',
      subtitle: 'Lazada Buy Now, Pay Later',
      shortMark: 'Laz',
      group: LoanPresetGroup.ewalletEcommerce,
      loanType: LoanType.bnpl,
      primaryColor: 0xFF0F146D,
      accentColor: 0xFFFF2D55,
    ),
    LoanProviderPreset(
      key: 'tiktok_paylater',
      name: 'TikTok PayLater',
      subtitle: 'TikTok Shop Installments',
      shortMark: 'TTPL',
      group: LoanPresetGroup.ewalletEcommerce,
      loanType: LoanType.bnpl,
      primaryColor: 0xFF111827,
      accentColor: 0xFFFE2C55,
    ),

    // BNPL & Consumer Lending Apps
    LoanProviderPreset(
      key: 'billease',
      name: 'BillEase',
      subtitle: 'BNPL & Cash Installments',
      shortMark: 'BE',
      group: LoanPresetGroup.bnplApps,
      loanType: LoanType.bnpl,
      primaryColor: 0xFF2563EB,
      accentColor: 0xFF93C5FD,
    ),
    LoanProviderPreset(
      key: 'home_credit',
      name: 'Home Credit',
      subtitle: 'Gadget, Appliance & Cash Loan',
      shortMark: 'HC',
      group: LoanPresetGroup.bnplApps,
      loanType: LoanType.cashLoan,
      primaryColor: 0xFFD32F2F,
      accentColor: 0xFFFFCDD2,
    ),
    LoanProviderPreset(
      key: 'atome',
      name: 'Atome',
      subtitle: '3-Month 0% BNPL & Card',
      shortMark: 'Atome',
      group: LoanPresetGroup.bnplApps,
      loanType: LoanType.bnpl,
      primaryColor: 0xFF111827,
      accentColor: 0xFFC6F135,
      textColor: 0xFFC6F135,
    ),
    LoanProviderPreset(
      key: 'tala',
      name: 'Tala',
      subtitle: 'Digital Cash Loan App',
      shortMark: 'Tala',
      group: LoanPresetGroup.bnplApps,
      loanType: LoanType.cashLoan,
      primaryColor: 0xFF0D9488,
      accentColor: 0xFF99F6E4,
    ),
    LoanProviderPreset(
      key: 'juanhand',
      name: 'JuanHand',
      subtitle: 'Online Cash Loan',
      shortMark: 'JH',
      group: LoanPresetGroup.bnplApps,
      loanType: LoanType.cashLoan,
      primaryColor: 0xFF15803D,
      accentColor: 0xFFFDE047,
    ),
    LoanProviderPreset(
      key: 'cashalo',
      name: 'Cashalo',
      subtitle: 'Personal & Shopping Loan',
      shortMark: 'Csh',
      group: LoanPresetGroup.bnplApps,
      loanType: LoanType.cashLoan,
      primaryColor: 0xFF2E7D32,
      accentColor: 0xFFA5D6A7,
    ),
    LoanProviderPreset(
      key: 'skyro',
      name: 'Skyro',
      subtitle: 'Product & Cash Financing',
      shortMark: 'Skyro',
      group: LoanPresetGroup.bnplApps,
      loanType: LoanType.cashLoan,
      primaryColor: 0xFF0284C7,
      accentColor: 0xFF38BDF8,
    ),
    LoanProviderPreset(
      key: 'salmon',
      name: 'Salmon',
      subtitle: 'Credit Line & Product Loan',
      shortMark: 'Slmn',
      group: LoanPresetGroup.bnplApps,
      loanType: LoanType.creditLine,
      primaryColor: 0xFFE11D48,
      accentColor: 0xFFFDA4AF,
    ),
    LoanProviderPreset(
      key: 'aeon',
      name: 'AEON Credit',
      subtitle: 'Installment Financing',
      shortMark: 'AEON',
      group: LoanPresetGroup.bnplApps,
      loanType: LoanType.cashLoan,
      primaryColor: 0xFF7E22CE,
      accentColor: 0xFFD8B4FE,
    ),

    // Bank & Government Loans
    LoanProviderPreset(
      key: 'bpi_loan',
      name: 'BPI Loan',
      subtitle: 'Personal, Auto, or Housing Loan',
      shortMark: 'BPI',
      group: LoanPresetGroup.bankGov,
      loanType: LoanType.bankLoan,
      primaryColor: 0xFFB11116,
      accentColor: 0xFFD4AF37,
    ),
    LoanProviderPreset(
      key: 'ub_loan',
      name: 'UnionBank Loan',
      subtitle: 'Quick Loan / Personal Loan',
      shortMark: 'UB',
      group: LoanPresetGroup.bankGov,
      loanType: LoanType.bankLoan,
      primaryColor: 0xFFF37021,
      accentColor: 0xFF1F2937,
    ),
    LoanProviderPreset(
      key: 'bdo_loan',
      name: 'BDO Loan',
      subtitle: 'Personal, Auto, or Home Loan',
      shortMark: 'BDO',
      group: LoanPresetGroup.bankGov,
      loanType: LoanType.bankLoan,
      primaryColor: 0xFF0038A8,
      accentColor: 0xFFFCD116,
    ),
    LoanProviderPreset(
      key: 'cimb_revi',
      name: 'CIMB REVI / Personal',
      subtitle: 'CIMB Credit Line or Cash Loan',
      shortMark: 'CIMB',
      group: LoanPresetGroup.bankGov,
      loanType: LoanType.creditLine,
      primaryColor: 0xFFD50000,
      accentColor: 0xFFFFFFFF,
    ),
    LoanProviderPreset(
      key: 'tonik_loan',
      name: 'Tonik Loan',
      subtitle: 'Quick Loan / Big Loan',
      shortMark: 'TNK',
      group: LoanPresetGroup.bankGov,
      loanType: LoanType.bankLoan,
      primaryColor: 0xFF6D28D9,
      accentColor: 0xFF38BDF8,
    ),
    LoanProviderPreset(
      key: 'sss_loan',
      name: 'SSS Loan',
      subtitle: 'SSS Salary or Calamity Loan',
      shortMark: 'SSS',
      group: LoanPresetGroup.bankGov,
      loanType: LoanType.government,
      primaryColor: 0xFF1E3A8A,
      accentColor: 0xFFFACC15,
    ),
    LoanProviderPreset(
      key: 'pagibig_loan',
      name: 'Pag-IBIG Loan',
      subtitle: 'Multi-Purpose or Housing Loan',
      shortMark: 'HDMF',
      group: LoanPresetGroup.bankGov,
      loanType: LoanType.government,
      primaryColor: 0xFF0B4F9C,
      accentColor: 0xFFFACC15,
    ),
    LoanProviderPreset(
      key: 'gsis_loan',
      name: 'GSIS Loan',
      subtitle: 'GSIS Policy / Conso-Loan',
      shortMark: 'GSIS',
      group: LoanPresetGroup.bankGov,
      loanType: LoanType.government,
      primaryColor: 0xFF047857,
      accentColor: 0xFFA7F3D0,
    ),
  ];

  static final Map<String, LoanProviderPreset> _byKey =
      <String, LoanProviderPreset>{for (final p in all) p.key: p};

  static LoanProviderPreset? byKey(String? key) {
    if (key == null) return null;
    return _byKey[key];
  }
}

/// Immutable tracked loan with minor-unit balances and installment schedule.
class Loan {
  const Loan({
    required this.id,
    required this.name,
    this.providerKey,
    required this.providerName,
    required this.loanType,
    required this.totalPayableMinor,
    required this.paidMinor,
    required this.installmentMinor,
    this.totalInstallments,
    this.paidInstallments = 0,
    required this.dueDayOfMonth,
    required this.nextDueDate,
    this.defaultAccountId,
    this.note = '',
    this.isPaidOff = false,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String? providerKey;
  final String providerName;
  final LoanType loanType;
  final int totalPayableMinor;
  final int paidMinor;
  final int installmentMinor;
  final int? totalInstallments;
  final int paidInstallments;
  final int dueDayOfMonth;
  final DateTime nextDueDate;
  final String? defaultAccountId;
  final String note;
  final bool isPaidOff;
  final DateTime createdAt;

  int get remainingMinor {
    final rem = totalPayableMinor - paidMinor;
    return rem < 0 ? 0 : rem;
  }

  double get progressRatio {
    if (totalPayableMinor <= 0) return isPaidOff ? 1.0 : 0.0;
    return (paidMinor / totalPayableMinor).clamp(0.0, 1.0);
  }

  Loan copyWith({
    String? id,
    String? name,
    String? providerKey,
    bool clearProviderKey = false,
    String? providerName,
    LoanType? loanType,
    int? totalPayableMinor,
    int? paidMinor,
    int? installmentMinor,
    int? totalInstallments,
    bool clearTotalInstallments = false,
    int? paidInstallments,
    int? dueDayOfMonth,
    DateTime? nextDueDate,
    String? defaultAccountId,
    bool clearDefaultAccountId = false,
    String? note,
    bool? isPaidOff,
    DateTime? createdAt,
  }) {
    return Loan(
      id: id ?? this.id,
      name: name ?? this.name,
      providerKey: clearProviderKey ? null : (providerKey ?? this.providerKey),
      providerName: providerName ?? this.providerName,
      loanType: loanType ?? this.loanType,
      totalPayableMinor: totalPayableMinor ?? this.totalPayableMinor,
      paidMinor: paidMinor ?? this.paidMinor,
      installmentMinor: installmentMinor ?? this.installmentMinor,
      totalInstallments: clearTotalInstallments
          ? null
          : (totalInstallments ?? this.totalInstallments),
      paidInstallments: paidInstallments ?? this.paidInstallments,
      dueDayOfMonth: dueDayOfMonth ?? this.dueDayOfMonth,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      defaultAccountId: clearDefaultAccountId
          ? null
          : (defaultAccountId ?? this.defaultAccountId),
      note: note ?? this.note,
      isPaidOff: isPaidOff ?? this.isPaidOff,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

/// Recorded payment against a [Loan].
class LoanPayment {
  const LoanPayment({
    required this.id,
    required this.loanId,
    required this.amountMinor,
    required this.date,
    this.accountId,
    this.transactionId,
    this.note = '',
  });

  final String id;
  final String loanId;
  final int amountMinor;
  final DateTime date;
  final String? accountId;
  final String? transactionId;
  final String note;
}
