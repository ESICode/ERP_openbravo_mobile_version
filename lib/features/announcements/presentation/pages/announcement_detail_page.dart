import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/error/error_mapper.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../announcements_providers.dart';
import '../../domain/entities/announcement.dart';

/// Read-only detail of one HR announcement.
class AnnouncementDetailPage extends ConsumerWidget {
  const AnnouncementDetailPage({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topInset = MediaQuery.paddingOf(context).top;
    final detail = ref.watch(announcementDetailProvider(id));

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppPalette.page,
        body: Column(
          children: [
            AppPageHeader(
              title: AppStrings.announcementDetailTitle,
              subtitle: AppStrings.announcementDetailSubtitle,
              topInset: topInset,
              subtitleIndent: false,
              onBack: () => _back(context),
            ),
            Expanded(
              child: detail.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => _ErrorBlock(
                  message: failureMessage(error),
                  onRetry: () => ref.invalidate(announcementDetailProvider(id)),
                ),
                data: (announcement) => SafeArea(
                  top: false,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 22, 16, 28),
                    children: [_DetailCard(announcement: announcement)],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.announcements);
    }
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({required this.announcement});

  final Announcement announcement;

  @override
  Widget build(BuildContext context) {
    final description = announcement.description.trim().isEmpty
        ? AppStrings.announcementNoDescription
        : announcement.description;
    final category = announcement.categoryTitle.trim();
    final organization = announcement.displayOrganization;
    final createdBy = announcement.createdBy.trim();
    final createdAt = announcement.createdAt;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppPalette.cardBorder),
        boxShadow: AppPalette.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              createdAt == null ? '-' : AppStrings.formatDate(createdAt),
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: AppPalette.muted,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.center,
            child: Text(
              announcement.title.trim().isEmpty
                  ? AppStrings.announcementFallbackTitle
                  : announcement.title,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                height: 1.2,
                color: AppPalette.ink,
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppPalette.cardBorder),
          const SizedBox(height: 14),
          const _SectionTitle(AppStrings.announcementInfoSection),
          const SizedBox(height: 6),
          _InfoTable(
            entries: [
              _InfoEntry(
                icon: Icons.toggle_on_outlined,
                label: AppStrings.announcementStatusLabel,
                value: announcement.isActive
                    ? AppStrings.announcementActive
                    : AppStrings.announcementInactive,
              ),
              _InfoEntry(
                icon: Icons.category_outlined,
                label: AppStrings.announcementCategoryLabel,
                value: category.isEmpty ? '-' : category,
              ),
              if (organization.isNotEmpty)
                _InfoEntry(
                  icon: Icons.business_outlined,
                  label: AppStrings.announcementOrganizationLabel,
                  value: organization,
                ),
              _InfoEntry(
                icon: Icons.calendar_today_outlined,
                label: AppStrings.announcementStartDateLabel,
                value: announcement.startDate == null
                    ? '-'
                    : AppStrings.formatDate(announcement.startDate!),
              ),
              _InfoEntry(
                icon: Icons.event_available_outlined,
                label: AppStrings.announcementEndDateLabel,
                value: announcement.endDate == null
                    ? '-'
                    : AppStrings.formatDate(announcement.endDate!),
              ),
              _InfoEntry(
                icon: Icons.person_outline_rounded,
                label: AppStrings.announcementCreatedByLabel,
                value: createdBy.isEmpty ? '-' : createdBy,
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppPalette.cardBorder),
          const SizedBox(height: 14),
          const _SectionTitle(AppStrings.announcementDescriptionSection),
          const SizedBox(height: 6),
          Text(
            description,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.55,
              color: AppPalette.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBlock extends StatelessWidget {
  const _ErrorBlock({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 42,
              color: AppPalette.faint,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppPalette.muted),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: onRetry,
              child: const Text(AppStrings.tryAgain),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: AppPalette.ink,
      ),
    );
  }
}

class _InfoEntry {
  const _InfoEntry({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;
}

/// The "Informasi pengumuman" block, matching the leave detail table.
class _InfoTable extends StatelessWidget {
  const _InfoTable({required this.entries});

  final List<_InfoEntry> entries;

  @override
  Widget build(BuildContext context) {
    return Table(
      columnWidths: const {
        0: IntrinsicColumnWidth(),
        1: IntrinsicColumnWidth(),
        2: IntrinsicColumnWidth(),
        3: FlexColumnWidth(),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        for (final entry in entries)
          TableRow(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8, top: 5, bottom: 5),
                child: Icon(entry.icon, size: 16, color: AppPalette.muted),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 6, top: 5, bottom: 5),
                child: Text(
                  entry.label,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: AppPalette.ink,
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(right: 8, top: 5, bottom: 5),
                child: Text(
                  ':',
                  style: TextStyle(fontSize: 12.5, color: AppPalette.ink),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Text(
                  entry.value,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    height: 1.45,
                    color: AppPalette.ink,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
