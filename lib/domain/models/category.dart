/// Whether a category classifies expenses or income.
enum CategoryType {
  expense('expense', 'Expense'),
  income('income', 'Income');

  const CategoryType(this.storageKey, this.label);

  final String storageKey;
  final String label;

  static CategoryType fromStorageKey(String key) {
    return CategoryType.values.firstWhere(
      (value) => value.storageKey == key,
      orElse: () => CategoryType.expense,
    );
  }
}

/// Immutable transaction category.
class Category {
  const Category({
    required this.id,
    required this.name,
    required this.type,
    required this.iconCode,
    required this.colorValue,
    this.isArchived = false,
    this.sortOrder = 0,
  });

  final String id;
  final String name;
  final CategoryType type;
  final int iconCode;
  final int colorValue;
  final bool isArchived;
  final int sortOrder;

  Category copyWith({
    String? id,
    String? name,
    CategoryType? type,
    int? iconCode,
    int? colorValue,
    bool? isArchived,
    int? sortOrder,
  }) {
    return Category(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      iconCode: iconCode ?? this.iconCode,
      colorValue: colorValue ?? this.colorValue,
      isArchived: isArchived ?? this.isArchived,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }
}
