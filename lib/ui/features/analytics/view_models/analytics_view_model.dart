import 'package:flutter/foundation.dart' hide Category;

import '../../../../data/repositories/transaction_repository.dart';
import '../../../../domain/models/app_settings.dart';
import '../../../../domain/models/category.dart';
import '../../../../domain/models/pay_period.dart';
import '../../../../domain/services/pay_period_calculator.dart';

/// Analytics timeframe options.
enum AnalyticsRange {
  currentPeriod('Current Period'),
  previousPeriod('Previous Period'),
  last30Days('Last 30 Days'),
  thisMonth('This Month');

  const AnalyticsRange(this.label);
  final String label;
}

/// Ranked expense category slice for donut chart & breakdown list.
class CategoryBreakdownSlice {
  const CategoryBreakdownSlice({
    required this.category,
    required this.amountMinor,
    required this.percent,
  });

  final Category category;
  final int amountMinor;
  final double percent;
}

/// Cash-flow totals for one historical period bar.
class PeriodCashFlowPoint {
  const PeriodCashFlowPoint({
    required this.period,
    required this.incomeMinor,
    required this.expenseMinor,
  });

  final PayPeriod period;
  final int incomeMinor;
  final int expenseMinor;
}

/// ViewModel loading category expense breakdowns and multi-period cash flow.
class AnalyticsViewModel extends ChangeNotifier {
  AnalyticsViewModel({required this._transactionRepo});

  final TransactionRepository _transactionRepo;

  AnalyticsRange _range = AnalyticsRange.currentPeriod;
  AnalyticsRange get range => _range;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isDisposed = false;

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  PeriodCashFlow _cashFlow = const PeriodCashFlow(
    incomeMinor: 0,
    expenseMinor: 0,
  );
  PeriodCashFlow get cashFlow => _cashFlow;

  List<CategoryBreakdownSlice> _categorySlices =
      const <CategoryBreakdownSlice>[];
  List<CategoryBreakdownSlice> get categorySlices => _categorySlices;

  List<PeriodCashFlowPoint> _trendPoints = const <PeriodCashFlowPoint>[];
  List<PeriodCashFlowPoint> get trendPoints => _trendPoints;

  Future<void> setRange(
    AnalyticsRange nextRange, {
    required AppSettings settings,
    required PayPeriod selectedPeriod,
    required List<Category> allCategories,
  }) async {
    _range = nextRange;
    await load(
      settings: settings,
      selectedPeriod: selectedPeriod,
      allCategories: allCategories,
    );
  }

  Future<void> load({
    required AppSettings settings,
    required PayPeriod selectedPeriod,
    required List<Category> allCategories,
  }) async {
    _isLoading = true;
    _safeNotify();

    try {
      final now = DateTime.now();
      final today = PayPeriodCalculator.dateOnly(now);
      final PayPeriod targetPeriod;

      switch (_range) {
        case AnalyticsRange.currentPeriod:
          targetPeriod = selectedPeriod;
        case AnalyticsRange.previousPeriod:
          targetPeriod = PayPeriodCalculator.previousPeriod(
            selectedPeriod,
            settings,
          );
        case AnalyticsRange.last30Days:
          targetPeriod = PayPeriod(
            start: today.subtract(const Duration(days: 29)),
            end: today,
          );
        case AnalyticsRange.thisMonth:
          targetPeriod = PayPeriod(
            start: DateTime(today.year, today.month, 1),
            end: DateTime(
              today.year,
              today.month,
              PayPeriodCalculator.daysInMonth(today.year, today.month),
            ),
          );
      }

      _cashFlow = await _transactionRepo.getPeriodCashFlow(targetPeriod);
      final rawByCat = await _transactionRepo.getExpenseByCategory(
        targetPeriod,
      );
      final catMap = <String, Category>{for (final c in allCategories) c.id: c};
      final totalExp = _cashFlow.expenseMinor;

      final slices = <CategoryBreakdownSlice>[];
      rawByCat.forEach((catId, amount) {
        final cat = catMap[catId];
        if (cat == null || amount <= 0) return;
        slices.add(
          CategoryBreakdownSlice(
            category: cat,
            amountMinor: amount,
            percent: totalExp <= 0 ? 0.0 : (amount / totalExp) * 100.0,
          ),
        );
      });
      _categorySlices = slices;

      final recent = PayPeriodCalculator.recentPeriods(now, settings, count: 6);
      final points = <PeriodCashFlowPoint>[];
      for (final p in recent) {
        final cf = await _transactionRepo.getPeriodCashFlow(p);
        points.add(
          PeriodCashFlowPoint(
            period: p,
            incomeMinor: cf.incomeMinor,
            expenseMinor: cf.expenseMinor,
          ),
        );
      }
      _trendPoints = points;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }
}
