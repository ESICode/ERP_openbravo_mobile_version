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
import '../widgets/announcement_widgets.dart';

/// Active announcements published by HR.
class AnnouncementsPage extends ConsumerWidget {
  const AnnouncementsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topInset = MediaQuery.paddingOf(context).top;
    final announcements = ref.watch(announcementsProvider);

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
              title: AppStrings.announcementsPageTitle,
              subtitle: AppStrings.announcementsPageSubtitle,
              topInset: topInset,
              titleSize: 22,
              subtitleIndent: false,
              onBack: () => _back(context),
            ),
            Expanded(
              child: SafeArea(
                top: false,
                child: RefreshIndicator(
                  color: AppPalette.accent,
                  backgroundColor: Colors.white,
                  onRefresh: () => _refresh(ref),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 22, 16, 32),
                    children: [
                      const Text(
                        AppStrings.announcementsListTitle,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppPalette.ink,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ..._buildList(context, ref, announcements),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> _refresh(WidgetRef ref) async {
    try {
      ref.invalidate(announcementsProvider);
      await ref.read(announcementsProvider.future);
    } on Object {
      // The provider already exposes the failure to the list below.
    }
  }

  List<Widget> _buildList(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<Announcement>> announcements,
  ) {
    return announcements.when(
      loading: () => const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 36),
          child: Center(child: CircularProgressIndicator()),
        ),
      ],
      error: (error, _) => [
        _ErrorBlock(
          message: failureMessage(error),
          onRetry: () => ref.invalidate(announcementsProvider),
        ),
      ],
      data: (items) {
        if (items.isEmpty) {
          return const [
            Padding(
              padding: EdgeInsets.symmetric(vertical: 36),
              child: Center(
                child: Text(
                  AppStrings.announcementEmpty,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppPalette.muted),
                ),
              ),
            ),
          ];
        }
        return [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            AnnouncementCard(
              announcement: items[i],
              onTap: () =>
                  context.push(Routes.announcementDetailPath(items[i].id)),
            ),
          ],
        ];
      },
    );
  }

  static void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.dashboard);
    }
  }
}

class _ErrorBlock extends StatelessWidget {
  const _ErrorBlock({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 38,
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
    );
  }
}
