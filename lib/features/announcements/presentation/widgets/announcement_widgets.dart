import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../domain/entities/announcement.dart';

/// The date range shown on cards: start - end, or whichever date exists.
String announcementPeriod(Announcement announcement) {
  final start = announcement.startDate;
  final end = announcement.endDate;
  if (start != null && end != null) {
    return AppStrings.formatDateRange(start, end);
  }
  if (start != null) return AppStrings.formatDate(start);
  final created = announcement.createdAt;
  if (created != null) return AppStrings.formatDate(created);
  return '-';
}

/// One announcement row with the same left-accent card shape as a leave card.
class AnnouncementCard extends StatelessWidget {
  const AnnouncementCard({
    required this.announcement,
    required this.onTap,
    super.key,
  });

  final Announcement announcement;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final active = announcement.isActive;
    final accent = active ? AppPalette.accent : AppPalette.faint;
    final category = announcement.categoryTitle.trim();
    final organization = announcement.displayOrganization;
    final meta = [
      if (organization.isNotEmpty) organization,
      announcementPeriod(announcement),
    ].join(' • ');

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.cardBorder),
        boxShadow: AppPalette.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 3,
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 13, 10, 13),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: AppPalette.iconTile,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.campaign_rounded,
                            size: 21,
                            color: AppPalette.accent,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      announcement.title.trim().isEmpty
                                          ? AppStrings.announcementFallbackTitle
                                          : announcement.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        height: 1.25,
                                        color: AppPalette.ink,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  AnnouncementStatusPill(active: active),
                                ],
                              ),
                              if (category.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                AnnouncementCategoryPill(label: category),
                              ],
                              const SizedBox(height: 6),
                              Text(
                                meta,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  height: 1.35,
                                  color: AppPalette.muted,
                                ),
                              ),
                              if (announcement.description
                                  .trim()
                                  .isNotEmpty) ...[
                                const SizedBox(height: 5),
                                Text(
                                  announcement.description,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    height: 1.4,
                                    color: AppPalette.muted,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Icon(
                            Icons.chevron_right_rounded,
                            size: 22,
                            color: AppPalette.faint,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AnnouncementStatusPill extends StatelessWidget {
  const AnnouncementStatusPill({required this.active, super.key});

  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: active ? AppPalette.successSurface : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        active
            ? AppStrings.announcementActive
            : AppStrings.announcementInactive,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: active ? AppPalette.success : AppPalette.muted,
        ),
      ),
    );
  }
}

class AnnouncementCategoryPill extends StatelessWidget {
  const AnnouncementCategoryPill({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppPalette.infoSurface,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: AppPalette.accent,
        ),
      ),
    );
  }
}
