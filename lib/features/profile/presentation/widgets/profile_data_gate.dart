import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/error/error_mapper.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../profile_providers.dart';

/// Waits for `GET /api/profile/me` before building a profile form.
///
/// [profileLoadProvider] hydrates the shared controller before its data state
/// is emitted, so [builder] can keep reading `profileControllerProvider` in its
/// `initState`. When the request fails, the form is still built from the
/// session/local values and the middleware message is shown above it.
class ProfileDataGate extends ConsumerWidget {
  const ProfileDataGate({required this.builder, super.key});

  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final load = ref.watch(profileLoadProvider);

    // Keep the form visible while a refresh is in flight (`AsyncLoading` with a
    // previous value); only a first load shows the spinner.
    if (load.isLoading && !load.hasValue) {
      return const Center(
        child: CircularProgressIndicator(color: AppPalette.accent),
      );
    }
    if (load.hasError && !load.hasValue) {
      return Column(
        children: [
          _ProfileLoadBanner(
            message: failureMessage(load.error!),
            onRetry: () => ref.invalidate(profileLoadProvider),
          ),
          Expanded(child: Builder(builder: builder)),
        ],
      );
    }
    return Builder(builder: builder);
  }
}

class _ProfileLoadBanner extends StatelessWidget {
  const _ProfileLoadBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: AppPalette.dangerSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: AppPalette.danger,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppPalette.danger,
                fontSize: 12.5,
                height: 1.4,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text(AppStrings.tryAgain),
          ),
        ],
      ),
    );
  }
}
