import '../models/app_settings.dart';
import '../models/pay_period.dart';
import '../models/recurring_rule.dart';

/// Deterministic date-only calculations for payday-aligned budget cycles and
/// recurring transaction schedules.
class PayPeriodCalculator {
  const PayPeriodCalculator._();

  static DateTime dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  static int daysInMonth(int year, int month) {
    return DateTime(year, month + 1, 0).day;
  }

  /// Clamps [day] into `[1, daysInMonth(year, month)]`.
  static DateTime clampedMonthDate(int year, int month, int day) {
    final maxDay = daysInMonth(year, month);
    final clamped = day < 1 ? 1 : (day > maxDay ? maxDay : day);
    return DateTime(year, month, clamped);
  }

  /// Computes the active [PayPeriod] containing [date] using [settings].
  static PayPeriod currentPeriod(DateTime date, AppSettings settings) {
    final d = dateOnly(date);
    switch (settings.cycleType) {
      case BudgetCycleType.semiMonthly:
        return _semiMonthlyPeriod(d, settings.payday1, settings.payday2);
      case BudgetCycleType.monthly:
        return _monthlyPeriod(d, settings.monthStartDay);
      case BudgetCycleType.calendarMonth:
        return PayPeriod(
          start: DateTime(d.year, d.month, 1),
          end: DateTime(d.year, d.month, daysInMonth(d.year, d.month)),
        );
    }
  }

  static PayPeriod previousPeriod(PayPeriod period, AppSettings settings) {
    final dayBefore = dateOnly(period.start).subtract(const Duration(days: 1));
    return currentPeriod(dayBefore, settings);
  }

  static PayPeriod nextPeriod(PayPeriod period, AppSettings settings) {
    final dayAfter = dateOnly(period.end).add(const Duration(days: 1));
    return currentPeriod(dayAfter, settings);
  }

  /// Returns [count] consecutive periods ending with the period containing [date],
  /// ordered chronologically from oldest to newest.
  static List<PayPeriod> recentPeriods(
    DateTime date,
    AppSettings settings, {
    int count = 6,
  }) {
    if (count <= 0) return const <PayPeriod>[];
    final periods = <PayPeriod>[];
    var cursor = currentPeriod(date, settings);
    periods.add(cursor);
    for (var i = 1; i < count; i++) {
      cursor = previousPeriod(cursor, settings);
      periods.add(cursor);
    }
    return periods.reversed.toList();
  }

  static PayPeriod _semiMonthlyPeriod(
    DateTime d,
    int rawPayday1,
    int rawPayday2,
  ) {
    var p1 = rawPayday1.clamp(1, 31);
    var p2 = rawPayday2.clamp(1, 31);
    if (p1 == p2) {
      // Degenerate config: treat as single monthly cycle on p1.
      return _monthlyPeriod(d, p1);
    }
    if (p1 > p2) {
      final tmp = p1;
      p1 = p2;
      p2 = tmp;
    }

    final d1 = clampedMonthDate(d.year, d.month, p1);
    final d2 = clampedMonthDate(d.year, d.month, p2);

    if (!d.isBefore(d2)) {
      final nextMonthFirstPayday = clampedMonthDate(d.year, d.month + 1, p1);
      return PayPeriod(
        start: d2,
        end: nextMonthFirstPayday.subtract(const Duration(days: 1)),
      );
    }
    if (!d.isBefore(d1)) {
      return PayPeriod(start: d1, end: d2.subtract(const Duration(days: 1)));
    }
    final prevMonthSecondPayday = clampedMonthDate(d.year, d.month - 1, p2);
    return PayPeriod(
      start: prevMonthSecondPayday,
      end: d1.subtract(const Duration(days: 1)),
    );
  }

  static PayPeriod _monthlyPeriod(DateTime d, int rawStartDay) {
    final startDay = rawStartDay.clamp(1, 31);
    final thisMonthStart = clampedMonthDate(d.year, d.month, startDay);
    if (!d.isBefore(thisMonthStart)) {
      final nextStart = clampedMonthDate(d.year, d.month + 1, startDay);
      return PayPeriod(
        start: thisMonthStart,
        end: nextStart.subtract(const Duration(days: 1)),
      );
    }
    final prevStart = clampedMonthDate(d.year, d.month - 1, startDay);
    return PayPeriod(
      start: prevStart,
      end: thisMonthStart.subtract(const Duration(days: 1)),
    );
  }

  /// Computes the next occurrence strictly after [fromDate] for a [RecurringRule].
  static DateTime nextOccurrenceForRule(RecurringRule rule, DateTime fromDate) {
    final d = dateOnly(fromDate);
    switch (rule.frequency) {
      case RecurrenceFrequency.daily:
        return DateTime(d.year, d.month, d.day + 1);
      case RecurrenceFrequency.weekly:
        return DateTime(d.year, d.month, d.day + 7);
      case RecurrenceFrequency.biweekly:
        return DateTime(d.year, d.month, d.day + 14);
      case RecurrenceFrequency.monthly:
        return clampedMonthDate(d.year, d.month + 1, rule.dayOfMonth);
      case RecurrenceFrequency.yearly:
        return clampedMonthDate(d.year + 1, d.month, rule.dayOfMonth);
      case RecurrenceFrequency.semiMonthly:
        var p1 = rule.dayOfMonth.clamp(1, 31);
        var p2 = (rule.secondDayOfMonth ?? 28).clamp(1, 31);
        if (p1 == p2) {
          return clampedMonthDate(d.year, d.month + 1, p1);
        }
        if (p1 > p2) {
          final tmp = p1;
          p1 = p2;
          p2 = tmp;
        }
        final firstInMonth = clampedMonthDate(d.year, d.month, p1);
        final secondInMonth = clampedMonthDate(d.year, d.month, p2);
        if (d.isBefore(firstInMonth)) {
          return firstInMonth;
        }
        if (d.isBefore(secondInMonth)) {
          return secondInMonth;
        }
        return clampedMonthDate(d.year, d.month + 1, p1);
    }
  }
}
