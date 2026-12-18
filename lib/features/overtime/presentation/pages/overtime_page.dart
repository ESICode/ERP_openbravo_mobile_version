import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/error/error_mapper.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../domain/entities/overtime_request.dart';
import '../../overtime_providers.dart';
import '../widgets/overtime_widgets.dart';

/// Overtime requests for the signed-in employee.
///
/// The list comes from `GET /api/overtime/my`; the status and month filters are
/// sent to the server, so a month with no requests returns an empty list rather
/// than filtering locally.
class OvertimePage extends ConsumerStatefulWidget {
  const OvertimePage({super.key});

  @override
  ConsumerState<OvertimePage> createState() => _OvertimePageState();
}

class _OvertimePageState extends ConsumerState<OvertimePage> {
  OvertimeStatusFilter _status = OvertimeStatusFilter.all;
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    // The provider is not autoDispose, so a filter picked during an earlier
    // visit is still cached. Apply this page's default filters so the cached
    // query cannot disagree with the visible bar.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _applyFilters();
    });
  }

  void _applyFilters() {
    ref
        .read(overtimeRequestsProvider.notifier)
        .setQuery(OvertimeQuery(month: _month, status: _status.status));
  }

  /// Opens the form and, after a successful create, swaps the list to the
  /// created request's month in memory without reloading or showing a spinner.
  Future<void> _openCreate() async {
    final result = await context
        .push<({OvertimeRequest request, DateTime month, String message})>(
          Routes.overtimeCreate,
        );
    if (!mounted || result == null) return;
    setState(() {
      _status = OvertimeStatusFilter.all;
      _month = result.month;
    });
    await ref
        .read(overtimeRequestsProvider.notifier)
        .addCreated(result.request, month: result.month);
    if (!mounted) return;
    if (result.message.trim().isNotEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(result.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final requests = ref.watch(overtimeRequestsProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          children: [
            AppPageHeader(
              title: AppStrings.overtimePageTitle,
              subtitle: AppStrings.overtimePageSubtitle,
              topInset: topInset,
              subtitleIndent: false,
              onBack: () => _back(context),
            ),
            Expanded(
              child: SafeArea(
                top: false,
                child: RefreshIndicator(
                  color: AppPalette.accent,
                  backgroundColor: Colors.white,
                  onRefresh: () =>
                      ref.read(overtimeRequestsProvider.notifier).refresh(),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(24, 22, 24, 110),
                    children: [
                      OvertimeFilterBar(
                        status: _status,
                        month: _month,
                        onStatusChanged: (status) {
                          setState(() => _status = status);
                          _applyFilters();
                        },
                        onMonthChanged: (month) {
                          setState(() => _month = month);
                          _applyFilters();
                        },
                      ),
                      const SizedBox(height: 26),
                      const Text(
                        AppStrings.overtimeHistoryTitle,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                          color: AppPalette.ink,
                        ),
                      ),
                      const SizedBox(height: 5),
                      ..._buildList(requests),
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
          tooltip: AppStrings.overtimeAddRequest,
          elevation: 3,
          shape: const CircleBorder(),
          child: const Icon(Icons.add_rounded, size: 30),
        ),
      ),
    );
  }

  List<Widget> _buildList(AsyncValue<List<OvertimeRequest>> requests) {
    return requests.when(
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
          onRetry: () => ref.read(overtimeRequestsProvider.notifier).refresh(),
        ),
      ],
      data: (items) {
        if (items.isEmpty) {
          return const [
            Padding(
              padding: EdgeInsets.symmetric(vertical: 36),
              child: Center(
                child: Text(
                  AppStrings.overtimeEmpty,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppPalette.muted),
                ),
              ),
            ),
          ];
        }
        return [
          for (var index = 0; index < items.length; index++) ...[
            if (index > 0) const SizedBox(height: 7),
            OvertimeCard(
              request: items[index],
              onTap: () =>
                  context.push(Routes.overtimeDetailPath(items[index].id)),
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
