import 'package:flutter/services.dart';

import '../l10n/app_strings.dart';

/// Formats whole-currency amounts with a comma thousands separator while the
/// user types, e.g. `45000000` becomes `45,000,000`.
class CurrencyAmountInputFormatter extends TextInputFormatter {
  const CurrencyAmountInputFormatter();

  /// Strips grouping separators and returns the raw integer amount.
  static int parse(String text) {
    final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(digits) ?? 0;
  }

  /// Formats an existing amount for an edit field, e.g. `45000000` becomes
  /// `45,000,000`.
  static String format(int amount) => AppStrings.formatAmount(amount);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue();

    final rawCursor = newValue.selection.baseOffset < 0
        ? text.length
        : newValue.selection.baseOffset.clamp(0, text.length);
    final digitsBeforeCursor = text
        .substring(0, rawCursor)
        .replaceAll(RegExp(r'[^0-9]'), '')
        .length;

    final formatted = _group(digits);
    var offset = 0;
    var seen = 0;
    while (offset < formatted.length && seen < digitsBeforeCursor) {
      if (formatted.codeUnitAt(offset) != 0x2C) seen++; // comma
      offset++;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: offset),
    );
  }

  static String _group(String digits) {
    final trimmed = digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final buffer = StringBuffer();
    for (var index = 0; index < trimmed.length; index++) {
      if (index > 0 && (trimmed.length - index) % 3 == 0) buffer.write(',');
      buffer.write(trimmed[index]);
    }
    return buffer.toString();
  }
}
