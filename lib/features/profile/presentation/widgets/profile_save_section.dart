import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';

/// Note plus the blue save button, matching the form mocks.
class ProfileSaveSection extends StatelessWidget {
  const ProfileSaveSection({
    required this.onPressed,
    this.label = AppStrings.saveChanges,
    this.note = AppStrings.profileSaveNote,
    this.isLoading = false,
    super.key,
  });

  final VoidCallback onPressed;
  final String label;

  /// Optional note above the button; pass null to hide it.
  final String? note;

  /// Shows a spinner and disables the button while a request is running.
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (note != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 16, 4, 16),
            child: Text(
              note!,
              style: const TextStyle(
                color: AppPalette.muted,
                fontSize: 12.5,
                height: 1.55,
              ),
            ),
          ),
        SizedBox(
          height: 52,
          child: FilledButton(
            onPressed: isLoading ? null : onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: AppPalette.accent,
              foregroundColor: Colors.white,
              disabledBackgroundColor: const Color(0x992F63FF),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: isLoading
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(label),
          ),
        ),
      ],
    );
  }
}
