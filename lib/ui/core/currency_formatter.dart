import 'package:intl/intl.dart';

/// Formats and parses integer minor-unit currency amounts (e.g., centavos).
class CurrencyFormatter {
  const CurrencyFormatter._();

  static final NumberFormat _decimalFmt = NumberFormat('#,##0.00', 'en_US');
  static final NumberFormat _compactFmt = NumberFormat('#,##0', 'en_US');

  static String format(
    int amountMinor, {
    required String symbol,
    bool showSign = false,
    bool compactWhole = false,
  }) {
    final isNeg = amountMinor < 0;
    final absMinor = amountMinor.abs();
    final major = absMinor / 100.0;
    final formatted = compactWhole && absMinor % 100 == 0
        ? _compactFmt.format(absMinor ~/ 100)
        : _decimalFmt.format(major);

    if (isNeg) {
      return '-$symbol$formatted';
    }
    if (showSign && amountMinor > 0) {
      return '+$symbol$formatted';
    }
    return '$symbol$formatted';
  }

  /// Parses user input like "1,250.50" or "500" into integer minor units.
  /// Returns `null` if invalid or negative.
  static int? parseMinorUnits(String raw, {bool allowZero = false}) {
    final cleaned = raw.trim().replaceAll(',', '').replaceAll(' ', '');
    if (cleaned.isEmpty) return null;
    final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(cleaned);
    if (match == null) {
      final parsedDouble = double.tryParse(cleaned);
      if (parsedDouble == null || parsedDouble < 0) return null;
      final minor = (parsedDouble * 100).round();
      if (!allowZero && minor == 0) return null;
      return minor;
    }
    final whole = int.parse(match.group(1)!);
    final fracStr = (match.group(2) ?? '').padRight(2, '0');
    final frac = int.parse(fracStr);
    final minor = whole * 100 + frac;
    if (!allowZero && minor == 0) return null;
    return minor;
  }

  static String toEditableDecimal(int amountMinor) {
    if (amountMinor % 100 == 0) {
      return (amountMinor ~/ 100).toString();
    }
    return (amountMinor / 100.0).toStringAsFixed(2);
  }
}
