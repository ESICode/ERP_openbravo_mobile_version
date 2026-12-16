import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/formatting/currency_input_formatter.dart';
import 'package:hr_app/core/l10n/app_strings.dart';

void main() {
  group('AppStrings currency formatting', () {
    test('groups thousands with commas', () {
      expect(AppStrings.formatAmount(0), '0');
      expect(AppStrings.formatAmount(450), '450');
      expect(AppStrings.formatAmount(1500), '1,500');
      expect(AppStrings.formatAmount(450000), '450,000');
      expect(AppStrings.formatAmount(45000000), '45,000,000');
      expect(AppStrings.formatAmount(-1500), '-1,500');
      expect(AppStrings.formatRupiah(45000000), 'Rp 45,000,000');
    });
  });

  group('CurrencyAmountInputFormatter', () {
    const formatter = CurrencyAmountInputFormatter();

    TextEditingValue type(String oldText, String newText) {
      return formatter.formatEditUpdate(
        TextEditingValue(
          text: oldText,
          selection: TextSelection.collapsed(offset: oldText.length),
        ),
        TextEditingValue(
          text: newText,
          selection: TextSelection.collapsed(offset: newText.length),
        ),
      );
    }

    test('groups digits with commas while typing', () {
      expect(type('', '4').text, '4');
      expect(type('4', '45').text, '45');
      expect(type('450', '4500').text, '4,500');
      expect(type('45,000', '45,0000').text, '450,000');
      expect(type('45,000,00', '45,000,000').text, '45,000,000');
    });

    test('drops non-digit characters and leading zeros', () {
      expect(type('', 'abc').text, '');
      expect(type('', '00120').text, '120');
      expect(type('', '45,000').text, '45,000');
    });

    test('keeps the caret after the digits typed before it', () {
      final value = formatter.formatEditUpdate(
        const TextEditingValue(
          text: '4500',
          selection: TextSelection.collapsed(offset: 4),
        ),
        const TextEditingValue(
          text: '45001',
          selection: TextSelection.collapsed(offset: 1),
        ),
      );
      expect(value.text, '45,001');
      expect(value.selection.baseOffset, 1);
    });

    test('parses the raw integer back out of the formatted text', () {
      expect(CurrencyAmountInputFormatter.parse('45,000,000'), 45000000);
      expect(CurrencyAmountInputFormatter.parse(''), 0);
      expect(CurrencyAmountInputFormatter.format(18500000), '18,500,000');
    });
  });
}
