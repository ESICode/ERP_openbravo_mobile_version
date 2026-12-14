import 'package:flutter/services.dart';

/// Shared text rules for the profile forms.
///
/// The formatters stop invalid characters while typing; the boolean helpers
/// are the save-time fallback for prefilled or pasted values.
abstract final class ProfileInputRules {
  static final RegExp _name = RegExp(r'^[\p{L} ]+$', unicode: true);
  static final RegExp _digits = RegExp(r'^[0-9]+$');
  static final RegExp _nameCharacter = RegExp(r'[\p{L} ]', unicode: true);

  /// Letters and spaces only: no digits, apostrophes, hyphens or periods.
  static final List<TextInputFormatter> nameFormatters = [
    FilteringTextInputFormatter.allow(_nameCharacter),
  ];

  /// Digits only, up to 16 characters: NIK and NPWP.
  static final List<TextInputFormatter> identityNumberFormatters = [
    FilteringTextInputFormatter.digitsOnly,
    LengthLimitingTextInputFormatter(16),
  ];

  static final List<TextInputFormatter> phoneFormatters = [
    FilteringTextInputFormatter.digitsOnly,
    LengthLimitingTextInputFormatter(15),
  ];

  static bool isName(String value) => _name.hasMatch(value.trim());

  static bool isDigits(String value) => _digits.hasMatch(value.trim());
}
