import 'package:intl/intl.dart';

/// Utilities for formatting and parsing integer minor currency units (paise).
///
/// Never uses floating-point math for monetary storage or parsing.
class CurrencyFormatter {
  const CurrencyFormatter._();

  /// Formats an integer amount in minor units (paise) into a localized string.
  ///
  /// Example: `25000` -> `₹250`, `25050` -> `₹250.50`.
  static String formatPaise(
    int paise, {
    String symbol = '₹',
    String locale = 'en_IN',
    bool showZeroDecimals = false,
  }) {
    final isNegative = paise < 0;
    final absPaise = paise.abs();
    final majorPart = absPaise ~/ 100;
    final minorPart = absPaise % 100;

    final intFormatter = NumberFormat.decimalPattern(locale);
    final formattedMajor = intFormatter.format(majorPart);

    final prefix = isNegative ? '-$symbol' : symbol;
    if (minorPart == 0 && !showZeroDecimals) {
      return '$prefix$formattedMajor';
    }
    final minorString = minorPart.toString().padLeft(2, '0');
    return '$prefix$formattedMajor.$minorString';
  }

  /// Formats an integer amount in paise compactly for chart axes (e.g. `₹1.5k`).
  static String formatCompactPaise(
    int paise, {
    String symbol = '₹',
  }) {
    final absMajor = paise.abs() ~/ 100;
    final sign = paise < 0 ? '-' : '';
    if (absMajor >= 100000) {
      final lakhs = absMajor / 100000;
      return '$sign$symbol${lakhs.toStringAsFixed(lakhs >= 10 ? 0 : 1)}L';
    }
    if (absMajor >= 1000) {
      final thousands = absMajor / 1000;
      return '$sign$symbol${thousands.toStringAsFixed(thousands >= 10 ? 0 : 1)}k';
    }
    return '$sign$symbol$absMajor';
  }

  /// Parses a user-entered currency string (e.g. "250.50", "1,200") to paise.
  ///
  /// Returns `null` if invalid or non-positive when [allowZero] is false.
  static int? parseMajorToPaise(String input, {bool allowZero = false}) {
    final sanitized = input.trim().replaceAll(',', '').replaceAll(' ', '');
    if (sanitized.isEmpty) return null;

    final regex = RegExp(r'^\d+(\.\d{1,2})?$');
    if (!regex.hasMatch(sanitized)) return null;

    final parts = sanitized.split('.');
    final major = int.tryParse(parts[0]);
    if (major == null) return null;

    var minor = 0;
    if (parts.length == 2) {
      final frac = parts[1].padRight(2, '0');
      minor = int.tryParse(frac) ?? 0;
    }

    final paise = major * 100 + minor;
    if (!allowZero && paise <= 0) return null;
    return paise;
  }

  /// Converts paise into a clean editable major-unit string without currency symbol.
  static String toEditableMajor(int paise) {
    final major = paise ~/ 100;
    final minor = paise % 100;
    if (minor == 0) {
      return major.toString();
    }
    return '$major.${minor.toString().padLeft(2, '0')}';
  }
}
