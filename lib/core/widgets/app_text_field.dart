import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Text field with the app's shared decoration and validation wiring.
class AppTextField extends StatelessWidget {
  const AppTextField({
    required this.controller,
    required this.label,
    this.hint,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.validator,
    this.onSubmitted,
    this.onChanged,
    this.suffixIcon,
    this.autofillHints,
    this.enabled = true,
    this.hasError = false,
    this.inputFormatters,
    this.style,
    this.textAlign = TextAlign.start,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final Widget? suffixIcon;
  final Iterable<String>? autofillHints;
  final bool enabled;
  final List<TextInputFormatter>? inputFormatters;
  final TextStyle? style;
  final TextAlign textAlign;

  /// Puts the field into its error state (red outline). The message itself is
  /// rendered once by the page, so no text is set here.
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // Keep the label neutral even when the field is invalid: only the outline
    // and the message below should turn red.
    final labelStyle = WidgetStateTextStyle.resolveWith((states) {
      return TextStyle(
        color: states.contains(WidgetState.focused)
            ? colors.primary
            : colors.onSurfaceVariant,
      );
    });

    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      validator: validator,
      onFieldSubmitted: onSubmitted,
      enabled: enabled,
      autofillHints: autofillHints,
      inputFormatters: inputFormatters,
      style: style,
      textAlign: textAlign,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        suffixIcon: suffixIcon,
        labelStyle: labelStyle,
        floatingLabelStyle: labelStyle,
        // A zero-size widget flips `_hasError` in InputDecorator, which paints
        // the red error border without adding a second copy of the message.
        error: hasError ? const SizedBox.shrink() : null,
      ),
      onChanged: onChanged,
    );
  }
}
