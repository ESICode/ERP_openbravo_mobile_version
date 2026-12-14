import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';

/// Floating identity card overlapping the blue header on the main page.
class ProfileIdentityCard extends StatelessWidget {
  const ProfileIdentityCard({
    required this.initial,
    required this.displayName,
    required this.employeeId,
    required this.onEdit,
    this.position = '',
    super.key,
  });

  final String initial;
  final String displayName;
  final String employeeId;
  final VoidCallback onEdit;

  /// `Jabatan` from `GET /api/profile/me`; hidden when empty.
  final String position;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppPalette.cardBorder),
        boxShadow: AppPalette.cardShadow,
      ),
      child: Column(
        children: [
          SizedBox(
            width: 72,
            height: 72,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: Color(0xFFEFF4FF),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    initial,
                    style: const TextStyle(
                      color: AppPalette.accent,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 2,
                  child: Material(
                    color: AppPalette.accent,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: onEdit,
                      child: Container(
                        width: 27,
                        height: 27,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(
                          Icons.edit_rounded,
                          color: Colors.white,
                          size: 13,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            displayName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppPalette.ink,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (position.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              position.trim(),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppPalette.muted,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          if (employeeId.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              '${AppStrings.employeeIdLabel} · $employeeId',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppPalette.muted, fontSize: 12.5),
            ),
          ],
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: const BoxDecoration(
              color: AppPalette.successSurface,
              borderRadius: BorderRadius.all(Radius.circular(20)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: AppPalette.success,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  AppStrings.activeStatus,
                  style: TextStyle(
                    color: AppPalette.success,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
