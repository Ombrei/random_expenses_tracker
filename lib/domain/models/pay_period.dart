import 'package:intl/intl.dart';

/// Inclusive date-only range representing one budget/payday period.
class PayPeriod {
  const PayPeriod({required this.start, required this.end});

  /// Inclusive start date (midnight local time).
  final DateTime start;

  /// Inclusive end date (midnight local time).
  final DateTime end;

  /// Exclusive upper-bound timestamp for SQLite queries (`end + 1 day` 00:00).
  DateTime get exclusiveEnd => DateTime(end.year, end.month, end.day + 1);

  int get totalDays => end.difference(start).inDays + 1;

  /// Days remaining from [referenceDate] through [end] inclusive (minimum 1 if
  /// inside the period, 0 if past).
  int daysRemainingFrom(DateTime referenceDate) {
    final ref = DateTime(
      referenceDate.year,
      referenceDate.month,
      referenceDate.day,
    );
    if (ref.isAfter(end)) return 0;
    if (ref.isBefore(start)) return totalDays;
    return end.difference(ref).inDays + 1;
  }

  /// Days until the day after [end] (the next payday / cycle start).
  int daysUntilNextCycle(DateTime referenceDate) {
    final ref = DateTime(
      referenceDate.year,
      referenceDate.month,
      referenceDate.day,
    );
    final nextStart = exclusiveEnd;
    final diff = nextStart.difference(ref).inDays;
    return diff < 0 ? 0 : diff;
  }

  String formatLabel({bool includeYear = false}) {
    final startFmt = DateFormat('MMM d');
    final endFmt = includeYear ? DateFormat('MMM d, y') : DateFormat('MMM d');
    if (start.year != end.year) {
      return '${DateFormat('MMM d, y').format(start)} – ${DateFormat('MMM d, y').format(end)}';
    }
    return '${startFmt.format(start)} – ${endFmt.format(end)}';
  }

  String formatShortLabel() {
    if (start.month == end.month && start.year == end.year) {
      return '${DateFormat('MMM d').format(start)}–${end.day}';
    }
    return '${DateFormat('M/d').format(start)}–${DateFormat('M/d').format(end)}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PayPeriod && other.start == start && other.end == end;
  }

  @override
  int get hashCode => Object.hash(start, end);
}
