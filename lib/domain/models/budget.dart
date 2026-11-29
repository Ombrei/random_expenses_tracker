import 'category.dart';

/// Budget threshold status for visual feedback.
enum BudgetStatus { ok, warning, exceeded }

/// Immutable budget configuration (either overall when [categoryId] is null,
/// or per-category).
class Budget {
  const Budget({
    required this.id,
    this.categoryId,
    required this.limitMinor,
    this.alertThresholdPercent = 80,
  });

  final String id;
  final String? categoryId;
  final int limitMinor;
  final int alertThresholdPercent;

  bool get isOverall => categoryId == null;

  Budget copyWith({
    String? id,
    String? categoryId,
    bool clearCategoryId = false,
    int? limitMinor,
    int? alertThresholdPercent,
  }) {
    return Budget(
      id: id ?? this.id,
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      limitMinor: limitMinor ?? this.limitMinor,
      alertThresholdPercent:
          alertThresholdPercent ?? this.alertThresholdPercent,
    );
  }
}

/// Computed spending progress for a [Budget] within a specific pay period.
class BudgetProgress {
  const BudgetProgress({
    required this.budget,
    required this.category,
    required this.spentMinor,
    required this.remainingMinor,
    required this.percentUsed,
    required this.dailySafeToSpendMinor,
    required this.status,
  });

  final Budget budget;
  final Category? category;
  final int spentMinor;
  final int remainingMinor;
  final double percentUsed;
  final int dailySafeToSpendMinor;
  final BudgetStatus status;
}
