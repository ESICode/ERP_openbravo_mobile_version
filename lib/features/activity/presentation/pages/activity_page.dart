import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/error/error_mapper.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../activity_providers.dart';
import '../../domain/entities/activity.dart';
import '../widgets/activity_widgets.dart';

/// Activities for the signed-in employee.
class ActivityPage extends ConsumerStatefulWidget {
  const ActivityPage({super.key});

  @override
  ConsumerState<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends ConsumerState<ActivityPage> {
  @override
  void initState() {
    super.initState();
    // The list provider survives navigation. A fresh visit always starts on the
    // current month, so a filter chosen during an earlier visit cannot make the
    // bar and the data disagree.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(activityFilterProvider.notifier).resetToCurrentMonth();
      }
    });
  }

  Future<void> _refresh() async {
    await ref.read(activityListProvider.notifier).refresh();
  }

  Future<void> _openCreate() async {
    final result = await context.push<Object?>(Routes.activityCreate);
    if (!mounted || result == null) return;
    if (result is ({Activity activity, String message})) {
      // Insert the returned row in memory and show its month.
      await ref.read(activityListProvider.notifier).addCreated(result.activity);
      if (!mounted) return;
      if (result.message.trim().isNotEmpty) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(result.message)));
      }
      return;
    }
    if (result is String && result.trim().isNotEmpty) {
      // Backwards-compatible path for callers that only return a message.
      ref.read(activityFilterProvider.notifier).resetToCurrentMonth();
      await ref.read(activityListProvider.notifier).refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(result)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final activities = ref.watch(activityListProvider);
    final query = ref.watch(activityFilterProvider);
    final statusFilter = ActivityStatusFilter.values.firstWhere(
      (filter) => filter.status == query.status,
      orElse: () => ActivityStatusFilter.all,
    );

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
              title: AppStrings.activityPageTitle,
              subtitle: AppStrings.activityPageSubtitle,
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
                  onRefresh: _refresh,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
                    children: [
                      ActivityFilterBar(
                        status: statusFilter,
                        month: query.month,
                        onStatusChanged: (status) => ref
                            .read(activityFilterProvider.notifier)
                            .setStatus(status.status),
                        onMonthChanged: (month) => ref
                            .read(activityFilterProvider.notifier)
                            .setMonth(month),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        AppStrings.activityHistoryTitle,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppPalette.ink,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ..._buildList(activities),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: _openCreate,
          backgroundColor: AppPalette.accent,
          foregroundColor: Colors.white,
          tooltip: AppStrings.activityAdd,
          elevation: 3,
          shape: const CircleBorder(),
          child: const Icon(Icons.add_rounded, size: 30),
        ),
      ),
    );
  }

  List<Widget> _buildList(AsyncValue<List<Activity>> activities) {
    return activities.when(
      skipLoadingOnReload: true,
      loading: () => const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 36),
          child: Center(child: CircularProgressIndicator()),
        ),
      ],
      error: (error, _) => [
        _ErrorBlock(
          message: failureMessage(error),
          onRetry: () => ref.read(activityListProvider.notifier).refresh(),
        ),
      ],
      data: (items) {
        if (items.isEmpty) {
          return const [
            Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  AppStrings.activityEmpty,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppPalette.muted),
                ),
              ),
            ),
          ];
        }
        final sorted = [...items]
          ..sort((a, b) => b.startDate.compareTo(a.startDate));
        return [
          for (var i = 0; i < sorted.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            ActivityCard(
              activity: sorted[i],
              onTap: () =>
                  context.push(Routes.activityDetailPath(sorted[i].id)),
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
    );
  }
}
