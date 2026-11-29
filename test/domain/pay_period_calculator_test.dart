import 'package:flutter_test/flutter_test.dart';
import 'package:random_expenses_tracker/domain/models/app_settings.dart';
import 'package:random_expenses_tracker/domain/models/finance_transaction.dart';
import 'package:random_expenses_tracker/domain/models/recurring_rule.dart';
import 'package:random_expenses_tracker/domain/services/pay_period_calculator.dart';

void main() {
  const semiMonthly13And28 = AppSettings(
    cycleType: BudgetCycleType.semiMonthly,
    payday1: 13,
    payday2: 28,
  );

  group('PayPeriodCalculator.currentPeriod (semi-monthly 13th & 28th)', () {
    test('handles date between 13th and 27th', () {
      final period = PayPeriodCalculator.currentPeriod(
        DateTime(2026, 11, 19),
        semiMonthly13And28,
      );
      expect(period.start, DateTime(2026, 11, 13));
      expect(period.end, DateTime(2026, 11, 27));
    });

    test('handles date on or after 28th across year boundary', () {
      final period = PayPeriodCalculator.currentPeriod(
        DateTime(2026, 12, 30),
        semiMonthly13And28,
      );
      expect(period.start, DateTime(2026, 12, 28));
      expect(period.end, DateTime(2027, 1, 12));
    });

    test('handles date before 13th looking back to previous month 28th', () {
      final period = PayPeriodCalculator.currentPeriod(
        DateTime(2027, 1, 5),
        semiMonthly13And28,
      );
      expect(period.start, DateTime(2026, 12, 28));
      expect(period.end, DateTime(2027, 1, 12));
    });

    test('clamps payday 30/31 cleanly in February (non-leap and leap)', () {
      const endOfMonthSemi = AppSettings(
        cycleType: BudgetCycleType.semiMonthly,
        payday1: 15,
        payday2: 30,
      );

      final nonLeap = PayPeriodCalculator.currentPeriod(
        DateTime(2026, 2, 28),
        endOfMonthSemi,
      );
      expect(nonLeap.start, DateTime(2026, 2, 28));
      expect(nonLeap.end, DateTime(2026, 3, 14));

      final leap = PayPeriodCalculator.currentPeriod(
        DateTime(2024, 2, 29),
        endOfMonthSemi,
      );
      expect(leap.start, DateTime(2024, 2, 29));
      expect(leap.end, DateTime(2024, 3, 14));
    });
  });

  group('Monthly, Calendar Month, and Navigation', () {
    test(
      'monthly custom start day spans startDay to next month startDay - 1',
      () {
        const monthly15 = AppSettings(
          cycleType: BudgetCycleType.monthly,
          monthStartDay: 15,
        );
        final p = PayPeriodCalculator.currentPeriod(
          DateTime(2026, 5, 10),
          monthly15,
        );
        expect(p.start, DateTime(2026, 4, 15));
        expect(p.end, DateTime(2026, 5, 14));
      },
    );

    test('calendarMonth spans 1st through last day of month', () {
      const cal = AppSettings(cycleType: BudgetCycleType.calendarMonth);
      final p = PayPeriodCalculator.currentPeriod(DateTime(2024, 2, 10), cal);
      expect(p.start, DateTime(2024, 2, 1));
      expect(p.end, DateTime(2024, 2, 29));
    });

    test('previousPeriod, nextPeriod, and recentPeriods stay contiguous', () {
      final recent = PayPeriodCalculator.recentPeriods(
        DateTime(2026, 11, 29),
        semiMonthly13And28,
        count: 4,
      );
      expect(recent.length, 4);
      for (var i = 1; i < recent.length; i++) {
        expect(recent[i].start, recent[i - 1].end.add(const Duration(days: 1)));
      }
      final prev = PayPeriodCalculator.previousPeriod(
        recent.last,
        semiMonthly13And28,
      );
      final next = PayPeriodCalculator.nextPeriod(prev, semiMonthly13And28);
      expect(prev, recent[recent.length - 2]);
      expect(next, recent.last);
    });
  });

  group('PayPeriodCalculator.nextOccurrenceForRule', () {
    test('semiMonthly rule alternates between 13th and 28th across months', () {
      final rule = RecurringRule(
        id: 'rec_salary',
        title: 'Salary',
        type: TransactionType.income,
        amountMinor: 2500000,
        accountId: 'acc_bank',
        frequency: RecurrenceFrequency.semiMonthly,
        dayOfMonth: 13,
        secondDayOfMonth: 28,
        nextRunDate: DateTime(2026, 12, 13),
      );

      final afterDec13 = PayPeriodCalculator.nextOccurrenceForRule(
        rule,
        DateTime(2026, 12, 13),
      );
      expect(afterDec13, DateTime(2026, 12, 28));

      final afterDec28 = PayPeriodCalculator.nextOccurrenceForRule(
        rule,
        DateTime(2026, 12, 28),
      );
      expect(afterDec28, DateTime(2027, 1, 13));
    });
  });
}
