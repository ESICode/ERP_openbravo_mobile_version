import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';

/// Bottom sheet that points the user to the system location settings.
///
/// The app never toggles the service itself; the action opens the native
/// location-settings screen so the user can enable GPS manually. A denied app
/// permission is not handled here: it is explained with a snackbar action
/// instead, so this sheet only ever appears when the device location service is
/// switched off.
Future<void> showLocationServiceSheet(
  BuildContext context, {
  required VoidCallback onEnable,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => LocationServiceSheet(onEnable: onEnable),
  );
}

class LocationServiceSheet extends StatelessWidget {
  const LocationServiceSheet({required this.onEnable, super.key});

  final VoidCallback onEnable;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 10, 24, bottomInset + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              tooltip: AppStrings.cancel,
              icon: const Icon(
                Icons.close_rounded,
                size: 22,
                color: AppPalette.muted,
              ),
            ),
          ),
          const _LocationIllustration(),
          const SizedBox(height: 24),
          const Text(
            AppStrings.clockLocationEnableTitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppPalette.ink,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            AppStrings.clockLocationEnableBody,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: AppPalette.muted,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                Navigator.of(context).pop();
                onEnable();
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppPalette.accent,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                AppStrings.clockLocationEnableAction,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Soft blue map illustration with a location pin, matching the app palette.
class _LocationIllustration extends StatelessWidget {
  const _LocationIllustration();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 150,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEAF0FF), Color(0xFFD9E6FF)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppPalette.border),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 26,
            right: 26,
            top: 34,
            bottom: 26,
            child: Icon(
              Icons.map_rounded,
              size: 118,
              color: Colors.white.withValues(alpha: 0.55),
            ),
          ),
          const Icon(
            Icons.location_on_rounded,
            size: 68,
            color: AppPalette.accent,
          ),
          Positioned(
            right: 18,
            top: 16,
            child: Container(
              padding: const EdgeInsets.all(9),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: AppPalette.softShadow,
              ),
              child: const Icon(
                Icons.gps_fixed_rounded,
                size: 18,
                color: AppPalette.accent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
