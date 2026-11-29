import 'package:material_ui/material_ui.dart';

/// Fixed catalog of `const IconData` values so release builds can safely
/// tree-shake icon fonts while storing icon codePoints in SQLite.
class IconCatalog {
  const IconCatalog._();

  static const List<IconData> accountIcons = <IconData>[
    Icons.payments_outlined,
    Icons.account_balance_outlined,
    Icons.account_balance_wallet_outlined,
    Icons.credit_card_outlined,
    Icons.savings_outlined,
    Icons.smartphone_outlined,
    Icons.currency_exchange_outlined,
    Icons.business_center_outlined,
  ];

  static const List<IconData> categoryIcons = <IconData>[
    Icons.restaurant_outlined,
    Icons.shopping_cart_outlined,
    Icons.directions_car_outlined,
    Icons.receipt_long_outlined,
    Icons.home_outlined,
    Icons.shopping_bag_outlined,
    Icons.medical_services_outlined,
    Icons.movie_outlined,
    Icons.autorenew_outlined,
    Icons.spa_outlined,
    Icons.category_outlined,
    Icons.local_cafe_outlined,
    Icons.flight_outlined,
    Icons.school_outlined,
    Icons.pets_outlined,
    Icons.fitness_center_outlined,
    Icons.work_outline,
    Icons.laptop_mac_outlined,
    Icons.card_giftcard_outlined,
    Icons.attach_money_outlined,
    Icons.trending_up_outlined,
    Icons.bolt_outlined,
    Icons.wifi_outlined,
    Icons.person_outline,
    Icons.water_drop_outlined,
    Icons.health_and_safety_outlined,
    Icons.request_quote_outlined,
  ];

  static const List<int> paletteColors = <int>[
    0xFF0F766E,
    0xFF1565C0,
    0xFF2E7D32,
    0xFFE65100,
    0xFFC2185B,
    0xFF6A1B9A,
    0xFF00838F,
    0xFFC62828,
    0xFF5D4037,
    0xFF283593,
    0xFF546E7A,
    0xFFD84315,
  ];

  static final Map<int, IconData> _codeLookup = <int, IconData>{
    for (final icon in <IconData>[...accountIcons, ...categoryIcons])
      icon.codePoint: icon,
  };

  static IconData byCode(
    int codePoint, {
    IconData fallback = Icons.category_outlined,
  }) {
    return _codeLookup[codePoint] ?? fallback;
  }
}
