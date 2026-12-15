import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';

/// White card with a section title, matching the opportunity mocks.
class OpportunityFormCard extends StatelessWidget {
  const OpportunityFormCard({
    required this.title,
    required this.children,
    super.key,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
              color: AppPalette.ink,
            ),
          ),
          const SizedBox(height: 18),
          for (var index = 0; index < children.length; index++) ...[
            if (index > 0) const SizedBox(height: 16),
            children[index],
          ],
        ],
      ),
    );
  }
}

/// Field caption with the red asterisk used for required fields.
class OpportunityFieldLabel extends StatelessWidget {
  const OpportunityFieldLabel({
    required this.label,
    this.isRequired = false,
    super.key,
  });

  final String label;
  final bool isRequired;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppPalette.ink,
            ),
          ),
        ),
        if (isRequired)
          const Text(
            ' *',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppPalette.danger,
            ),
          ),
      ],
    );
  }
}

/// Bordered text field shared by the three opportunity forms.
class OpportunityTextField extends StatelessWidget {
  const OpportunityTextField({
    required this.label,
    required this.hint,
    this.controller,
    this.isRequired = false,
    this.hasError = false,
    this.readOnly = false,
    this.filled = false,
    this.maxLines = 1,
    this.keyboardType,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.sentences,
    this.onChanged,
    super.key,
  });

  final String label;
  final String hint;
  final TextEditingController? controller;
  final bool isRequired;
  final bool hasError;
  final bool readOnly;
  final bool filled;
  final int maxLines;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final multiline = maxLines > 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OpportunityFieldLabel(label: label, isRequired: isRequired),
        const SizedBox(height: 8),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: 14,
            vertical: multiline ? 10 : 0,
          ),
          decoration: BoxDecoration(
            color: filled ? const Color(0xFFF8FAFC) : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: hasError ? AppPalette.danger : AppPalette.fieldBorder,
            ),
          ),
          child: TextField(
            controller: controller,
            readOnly: readOnly,
            maxLines: maxLines,
            keyboardType: keyboardType,
            inputFormatters: inputFormatters,
            textCapitalization: textCapitalization,
            onChanged: onChanged,
            style: const TextStyle(fontSize: 13.5, color: AppPalette.ink),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              hintText: hint,
              hintStyle: const TextStyle(
                fontSize: 13.5,
                color: AppPalette.faint,
              ),
              contentPadding: EdgeInsets.symmetric(
                vertical: multiline ? 4 : 13,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Tappable field that opens an option sheet, with a chevron like a dropdown.
class OpportunitySelectField extends StatelessWidget {
  const OpportunitySelectField({
    required this.label,
    required this.hint,
    required this.onTap,
    this.value,
    this.isRequired = false,
    this.hasError = false,
    super.key,
  });

  final String label;
  final String hint;
  final VoidCallback onTap;
  final String? value;
  final bool isRequired;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OpportunityFieldLabel(label: label, isRequired: isRequired),
        const SizedBox(height: 8),
        _FieldShell(
          hasError: hasError,
          onTap: onTap,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  value ?? hint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: value == null ? AppPalette.faint : AppPalette.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: AppPalette.muted,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Read-only date field with a trailing calendar icon.
class OpportunityDateField extends StatelessWidget {
  const OpportunityDateField({
    required this.label,
    required this.value,
    required this.onTap,
    this.isRequired = false,
    this.hasError = false,
    super.key,
  });

  final String label;
  final String? value;
  final VoidCallback onTap;
  final bool isRequired;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OpportunityFieldLabel(label: label, isRequired: isRequired),
        const SizedBox(height: 8),
        _FieldShell(
          hasError: hasError,
          onTap: onTap,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  value ?? AppStrings.opportunityDatePlaceholder,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: value == null ? AppPalette.faint : AppPalette.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.calendar_today_rounded,
                size: 16,
                color: AppPalette.muted,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Picker field with a search button and the blue "add" button from the mock.
class OpportunitySearchField extends StatelessWidget {
  const OpportunitySearchField({
    required this.label,
    required this.hint,
    required this.onPick,
    required this.onAdd,
    this.value,
    this.isRequired = false,
    this.hasError = false,
    super.key,
  });

  final String label;
  final String hint;
  final VoidCallback onPick;
  final VoidCallback onAdd;
  final String? value;
  final bool isRequired;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OpportunityFieldLabel(label: label, isRequired: isRequired),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _FieldShell(
                hasError: hasError,
                onTap: onPick,
                child: Text(
                  value ?? hint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: value == null ? AppPalette.faint : AppPalette.ink,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            _SquareIconButton(
              icon: Icons.search_rounded,
              onTap: onPick,
              background: Colors.white,
              border: AppPalette.fieldBorder,
              foreground: AppPalette.accent,
            ),
            const SizedBox(width: 8),
            _SquareIconButton(
              icon: Icons.add_rounded,
              onTap: onAdd,
              background: AppPalette.accent,
              border: AppPalette.accent,
              foreground: Colors.white,
            ),
          ],
        ),
      ],
    );
  }
}

/// Fixed "Batal / Simpan" bar at the bottom of the forms.
class OpportunityActionBar extends StatelessWidget {
  const OpportunityActionBar({
    required this.onCancel,
    required this.onSave,
    this.isSaving = false,
    super.key,
  });

  final VoidCallback onCancel;
  final VoidCallback onSave;
  final bool isSaving;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + bottomInset),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppPalette.cardBorder)),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: isSaving ? null : onCancel,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 48),
                foregroundColor: AppPalette.accent,
                side: const BorderSide(color: AppPalette.fieldBorder),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                AppStrings.opportunityCancel,
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton(
              onPressed: isSaving ? null : onSave,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 48),
                backgroundColor: AppPalette.accent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      AppStrings.opportunitySave,
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Searchable option sheet used by the Pelanggan and Kontak pickers.
Future<String?> showOpportunityPicker({
  required BuildContext context,
  required String title,
  required String hint,
  required List<String> options,
  String? selected,
  String emptyLabel = AppStrings.opportunityEmpty,
}) {
  return showModalBottomSheet<String>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => _OpportunityPickerSheet(
      title: title,
      hint: hint,
      options: options,
      selected: selected,
      emptyLabel: emptyLabel,
    ),
  );
}

class _OpportunityPickerSheet extends StatefulWidget {
  const _OpportunityPickerSheet({
    required this.title,
    required this.hint,
    required this.options,
    required this.emptyLabel,
    this.selected,
  });

  final String title;
  final String hint;
  final List<String> options;
  final String emptyLabel;
  final String? selected;

  @override
  State<_OpportunityPickerSheet> createState() =>
      _OpportunityPickerSheetState();
}

class _OpportunityPickerSheetState extends State<_OpportunityPickerSheet> {
  final TextEditingController _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _query.text.trim().toLowerCase();
    final matches = [
      for (final option in widget.options)
        if (query.isEmpty || option.toLowerCase().contains(query)) option,
    ];

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.6,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                widget.title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppPalette.ink,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: TextField(
                controller: _query,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(fontSize: 13.5),
                decoration: InputDecoration(
                  hintText: widget.hint,
                  hintStyle: const TextStyle(
                    fontSize: 13.5,
                    color: AppPalette.faint,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: AppPalette.muted,
                  ),
                  isDense: true,
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  contentPadding: const EdgeInsets.symmetric(vertical: 13),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppPalette.cardBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppPalette.cardBorder),
                  ),
                ),
              ),
            ),
            Expanded(
              child: matches.isEmpty
                  ? Center(
                      child: Text(
                        widget.emptyLabel,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppPalette.muted),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                      itemCount: matches.length,
                      separatorBuilder: (_, _) =>
                          const Divider(height: 1, color: Color(0xFFEFF3F9)),
                      itemBuilder: (context, index) {
                        final option = matches[index];
                        final isSelected = option == widget.selected;
                        return ListTile(
                          title: Text(
                            option,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: AppPalette.ink,
                            ),
                          ),
                          trailing: isSelected
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 20,
                                  color: AppPalette.accent,
                                )
                              : null,
                          onTap: () => Navigator.of(context).pop(option),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldShell extends StatelessWidget {
  const _FieldShell({
    required this.child,
    required this.onTap,
    this.hasError = false,
  });

  final Widget child;
  final VoidCallback onTap;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: hasError ? AppPalette.danger : AppPalette.fieldBorder,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _SquareIconButton extends StatelessWidget {
  const _SquareIconButton({
    required this.icon,
    required this.onTap,
    required this.background,
    required this.border,
    required this.foreground,
  });

  final IconData icon;
  final VoidCallback onTap;
  final Color background;
  final Color border;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 46,
      height: 46,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: border),
            ),
            child: Icon(icon, size: 20, color: foreground),
          ),
        ),
      ),
    );
  }
}
