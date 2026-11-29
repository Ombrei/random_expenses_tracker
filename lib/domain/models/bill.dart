import 'package:material_ui/material_ui.dart';

/// Category of recurring household or personal bill.
enum BillCategory {
  electricity('electricity', 'Electricity', Icons.bolt_outlined, 0xFFE65100),
  water('water', 'Water', Icons.water_drop_outlined, 0xFF0277BD),
  internet('internet', 'Internet & Cable', Icons.wifi_outlined, 0xFF00838F),
  mobile('mobile', 'Mobile Postpaid', Icons.smartphone_outlined, 0xFF1565C0),
  housing('housing', 'Housing / Dues', Icons.home_outlined, 0xFF5D4037),
  creditCard(
    'credit_card',
    'Credit Card',
    Icons.credit_card_outlined,
    0xFF6A1B9A,
  ),
  insurance(
    'insurance',
    'Insurance / HMO',
    Icons.health_and_safety_outlined,
    0xFF2E7D32,
  ),
  other('other', 'Other Bill', Icons.receipt_long_outlined, 0xFF546E7A);

  const BillCategory(this.storageKey, this.label, this.icon, this.defaultColor);

  final String storageKey;
  final String label;
  final IconData icon;
  final int defaultColor;

  static BillCategory fromStorageKey(String key) {
    return BillCategory.values.firstWhere(
      (v) => v.storageKey == key,
      orElse: () => BillCategory.other,
    );
  }
}

/// Preset Philippine utility / telecom / household biller.
class BillerPreset {
  const BillerPreset({
    required this.key,
    required this.name,
    required this.subtitle,
    required this.shortMark,
    required this.category,
    required this.primaryColor,
    required this.accentColor,
  });

  final String key;
  final String name;
  final String subtitle;
  final String shortMark;
  final BillCategory category;
  final int primaryColor;
  final int accentColor;
}

/// Curated catalog of common Philippine monthly billers.
class PhBillerCatalog {
  const PhBillerCatalog._();

  static const List<BillerPreset> all = <BillerPreset>[
    // Electricity
    BillerPreset(
      key: 'meralco',
      name: 'Meralco',
      subtitle: 'Manila Electric Company',
      shortMark: 'MER',
      category: BillCategory.electricity,
      primaryColor: 0xFFE65100,
      accentColor: 0xFFFDE047,
    ),
    BillerPreset(
      key: 'veco',
      name: 'VECO',
      subtitle: 'Visayan Electric Company',
      shortMark: 'VECO',
      category: BillCategory.electricity,
      primaryColor: 0xFF1D4ED8,
      accentColor: 0xFFFACC15,
    ),
    BillerPreset(
      key: 'davao_light',
      name: 'Davao Light',
      subtitle: 'Davao Light & Power Co.',
      shortMark: 'DLPC',
      category: BillCategory.electricity,
      primaryColor: 0xFFB45309,
      accentColor: 0xFFFDE047,
    ),

    // Water
    BillerPreset(
      key: 'maynilad',
      name: 'Maynilad',
      subtitle: 'Maynilad Water Services',
      shortMark: 'MYN',
      category: BillCategory.water,
      primaryColor: 0xFF0284C7,
      accentColor: 0xFFBAE6FD,
    ),
    BillerPreset(
      key: 'manila_water',
      name: 'Manila Water',
      subtitle: 'East Zone Water Utility',
      shortMark: 'MW',
      category: BillCategory.water,
      primaryColor: 0xFF0369A1,
      accentColor: 0xFF38BDF8,
    ),
    BillerPreset(
      key: 'primewater',
      name: 'PrimeWater',
      subtitle: 'PrimeWater Infrastructure',
      shortMark: 'PW',
      category: BillCategory.water,
      primaryColor: 0xFF0E7490,
      accentColor: 0xFF67E8F9,
    ),

    // Internet & Cable
    BillerPreset(
      key: 'pldt',
      name: 'PLDT Home',
      subtitle: 'PLDT Fibr / Landline',
      shortMark: 'PLDT',
      category: BillCategory.internet,
      primaryColor: 0xFFC62828,
      accentColor: 0xFFFFCDD2,
    ),
    BillerPreset(
      key: 'converge',
      name: 'Converge ICT',
      subtitle: 'Converge FiberX Internet',
      shortMark: 'CNVG',
      category: BillCategory.internet,
      primaryColor: 0xFF0D9488,
      accentColor: 0xFF99F6E4,
    ),
    BillerPreset(
      key: 'globe_home',
      name: 'Globe At Home',
      subtitle: 'Globe GFiber / Broadband',
      shortMark: 'GLOBE',
      category: BillCategory.internet,
      primaryColor: 0xFF1D4ED8,
      accentColor: 0xFF93C5FD,
    ),
    BillerPreset(
      key: 'sky_fiber',
      name: 'Sky Fiber / Cable',
      subtitle: 'SKY Broadband & Cable TV',
      shortMark: 'SKY',
      category: BillCategory.internet,
      primaryColor: 0xFF0284C7,
      accentColor: 0xFFFDE047,
    ),

    // Mobile Postpaid
    BillerPreset(
      key: 'smart_postpaid',
      name: 'Smart Postpaid',
      subtitle: 'Smart Signature / Mobile Plan',
      shortMark: 'SMART',
      category: BillCategory.mobile,
      primaryColor: 0xFF15803D,
      accentColor: 0xFF86EFAC,
    ),
    BillerPreset(
      key: 'globe_postpaid',
      name: 'Globe Postpaid',
      subtitle: 'Globe Mobile Postpaid Plan',
      shortMark: 'GLOBE',
      category: BillCategory.mobile,
      primaryColor: 0xFF2563EB,
      accentColor: 0xFFBFDBFE,
    ),

    // Housing, Credit Card, Insurance
    BillerPreset(
      key: 'hoa_dues',
      name: 'Condo / HOA Dues',
      subtitle: 'Monthly Association Dues',
      shortMark: 'HOA',
      category: BillCategory.housing,
      primaryColor: 0xFF5D4037,
      accentColor: 0xFFD7CCC8,
    ),
    BillerPreset(
      key: 'cc_bill',
      name: 'Credit Card Bill',
      subtitle: 'Monthly Card Statement',
      shortMark: 'CC',
      category: BillCategory.creditCard,
      primaryColor: 0xFF6A1B9A,
      accentColor: 0xFFE1BEE7,
    ),
    BillerPreset(
      key: 'hmo_insurance',
      name: 'Insurance / HMO',
      subtitle: 'Life, Health, or Car Insurance',
      shortMark: 'INS',
      category: BillCategory.insurance,
      primaryColor: 0xFF2E7D32,
      accentColor: 0xFFA5D6A7,
    ),
  ];

  static final Map<String, BillerPreset> _byKey = <String, BillerPreset>{
    for (final p in all) p.key: p,
  };

  static BillerPreset? byKey(String? key) {
    if (key == null) return null;
    return _byKey[key];
  }
}

/// Immutable tracked recurring bill (supports variable monthly amounts like
/// Meralco or Maynilad).
class Bill {
  const Bill({
    required this.id,
    required this.name,
    this.billerKey,
    required this.category,
    required this.amountMinor,
    required this.dueDayOfMonth,
    required this.nextDueDate,
    this.defaultAccountId,
    this.note = '',
    this.isActive = true,
    this.lastPaidDate,
    this.lastPaidAmountMinor,
  });

  final String id;
  final String name;
  final String? billerKey;
  final BillCategory category;
  final int amountMinor;
  final int dueDayOfMonth;
  final DateTime nextDueDate;
  final String? defaultAccountId;
  final String note;
  final bool isActive;
  final DateTime? lastPaidDate;
  final int? lastPaidAmountMinor;

  bool isOverdueAt(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(nextDueDate.year, nextDueDate.month, nextDueDate.day);
    return isActive && due.isBefore(today);
  }

  Bill copyWith({
    String? id,
    String? name,
    String? billerKey,
    bool clearBillerKey = false,
    BillCategory? category,
    int? amountMinor,
    int? dueDayOfMonth,
    DateTime? nextDueDate,
    String? defaultAccountId,
    bool clearDefaultAccountId = false,
    String? note,
    bool? isActive,
    DateTime? lastPaidDate,
    int? lastPaidAmountMinor,
  }) {
    return Bill(
      id: id ?? this.id,
      name: name ?? this.name,
      billerKey: clearBillerKey ? null : (billerKey ?? this.billerKey),
      category: category ?? this.category,
      amountMinor: amountMinor ?? this.amountMinor,
      dueDayOfMonth: dueDayOfMonth ?? this.dueDayOfMonth,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      defaultAccountId: clearDefaultAccountId
          ? null
          : (defaultAccountId ?? this.defaultAccountId),
      note: note ?? this.note,
      isActive: isActive ?? this.isActive,
      lastPaidDate: lastPaidDate ?? this.lastPaidDate,
      lastPaidAmountMinor: lastPaidAmountMinor ?? this.lastPaidAmountMinor,
    );
  }
}
