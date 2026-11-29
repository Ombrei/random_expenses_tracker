/// Supported transaction kinds.
enum TransactionType {
  expense('expense', 'Expense'),
  income('income', 'Income'),
  transfer('transfer', 'Transfer');

  const TransactionType(this.storageKey, this.label);

  final String storageKey;
  final String label;

  static TransactionType fromStorageKey(String key) {
    return TransactionType.values.firstWhere(
      (value) => value.storageKey == key,
      orElse: () => TransactionType.expense,
    );
  }
}

/// Immutable financial transaction stored with integer minor-unit amounts.
class FinanceTransaction {
  const FinanceTransaction({
    required this.id,
    required this.type,
    required this.amountMinor,
    required this.accountId,
    this.toAccountId,
    this.categoryId,
    required this.date,
    this.note = '',
    this.tagIds = const <String>[],
    this.recurringRuleId,
    this.autoPostBatchId,
    required this.createdAt,
  });

  final String id;
  final TransactionType type;
  final int amountMinor;
  final String accountId;
  final String? toAccountId;
  final String? categoryId;
  final DateTime date;
  final String note;
  final List<String> tagIds;
  final String? recurringRuleId;
  final String? autoPostBatchId;
  final DateTime createdAt;

  FinanceTransaction copyWith({
    String? id,
    TransactionType? type,
    int? amountMinor,
    String? accountId,
    String? toAccountId,
    bool clearToAccountId = false,
    String? categoryId,
    bool clearCategoryId = false,
    DateTime? date,
    String? note,
    List<String>? tagIds,
    String? recurringRuleId,
    String? autoPostBatchId,
    DateTime? createdAt,
  }) {
    return FinanceTransaction(
      id: id ?? this.id,
      type: type ?? this.type,
      amountMinor: amountMinor ?? this.amountMinor,
      accountId: accountId ?? this.accountId,
      toAccountId: clearToAccountId ? null : (toAccountId ?? this.toAccountId),
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      date: date ?? this.date,
      note: note ?? this.note,
      tagIds: tagIds ?? this.tagIds,
      recurringRuleId: recurringRuleId ?? this.recurringRuleId,
      autoPostBatchId: autoPostBatchId ?? this.autoPostBatchId,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
