import 'finance_transaction.dart';

/// Supported recurrence frequencies for scheduled transactions.
enum RecurrenceFrequency {
  daily('daily', 'Daily'),
  weekly('weekly', 'Weekly'),
  biweekly('biweekly', 'Every 2 Weeks'),
  semiMonthly('semi_monthly', 'Semi-monthly (e.g., 13th & 28th)'),
  monthly('monthly', 'Monthly'),
  yearly('yearly', 'Yearly');

  const RecurrenceFrequency(this.storageKey, this.label);

  final String storageKey;
  final String label;

  static RecurrenceFrequency fromStorageKey(String key) {
    return RecurrenceFrequency.values.firstWhere(
      (value) => value.storageKey == key,
      orElse: () => RecurrenceFrequency.monthly,
    );
  }
}

/// Immutable recurring transaction or subscription rule.
class RecurringRule {
  const RecurringRule({
    required this.id,
    required this.title,
    required this.type,
    required this.amountMinor,
    required this.accountId,
    this.toAccountId,
    this.categoryId,
    required this.frequency,
    required this.dayOfMonth,
    this.secondDayOfMonth,
    required this.nextRunDate,
    this.isActive = true,
    this.lastAutoPostedAt,
    this.note = '',
  });

  final String id;
  final String title;
  final TransactionType type;
  final int amountMinor;
  final String accountId;
  final String? toAccountId;
  final String? categoryId;
  final RecurrenceFrequency frequency;
  final int dayOfMonth;
  final int? secondDayOfMonth;
  final DateTime nextRunDate;
  final bool isActive;
  final DateTime? lastAutoPostedAt;
  final String note;

  RecurringRule copyWith({
    String? id,
    String? title,
    TransactionType? type,
    int? amountMinor,
    String? accountId,
    String? toAccountId,
    bool clearToAccountId = false,
    String? categoryId,
    bool clearCategoryId = false,
    RecurrenceFrequency? frequency,
    int? dayOfMonth,
    int? secondDayOfMonth,
    bool clearSecondDayOfMonth = false,
    DateTime? nextRunDate,
    bool? isActive,
    DateTime? lastAutoPostedAt,
    bool clearLastAutoPostedAt = false,
    String? note,
  }) {
    return RecurringRule(
      id: id ?? this.id,
      title: title ?? this.title,
      type: type ?? this.type,
      amountMinor: amountMinor ?? this.amountMinor,
      accountId: accountId ?? this.accountId,
      toAccountId: clearToAccountId ? null : (toAccountId ?? this.toAccountId),
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      frequency: frequency ?? this.frequency,
      dayOfMonth: dayOfMonth ?? this.dayOfMonth,
      secondDayOfMonth: clearSecondDayOfMonth
          ? null
          : (secondDayOfMonth ?? this.secondDayOfMonth),
      nextRunDate: nextRunDate ?? this.nextRunDate,
      isActive: isActive ?? this.isActive,
      lastAutoPostedAt: clearLastAutoPostedAt
          ? null
          : (lastAutoPostedAt ?? this.lastAutoPostedAt),
      note: note ?? this.note,
    );
  }
}
