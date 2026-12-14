import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/error/error_mapper.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../domain/entities/leave_request.dart';
import '../../leave_providers.dart';
import '../widgets/leave_widgets.dart';

/// Leave and permission requests for the signed-in employee.
///
/// The list comes from `GET /api/leave/my`; the status and month filters are
/// sent to the server, so a month with no requests returns an empty list rather
/// than filtering locally.
class LeaveRequestPage extends ConsumerStatefulWidget {
  const LeaveRequestPage({super.key});

  @override
  ConsumerState<LeaveRequestPage> createState() => _LeaveRequestPageState();
}

class _LeaveRequestPageState extends ConsumerState<LeaveRequestPage> {
  LeaveStatusFilter _status = LeaveStatusFilter.all;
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
        .read(leaveRequestsProvider.notifier)
        .setQuery(LeaveQuery(month: _month, status: _status.status));
  }

  /// Opens the form and, after a successful create, returns the list to the
  /// current month so the new row is visible.
  ///
  /// The request was created through the API, so the list is refetched even
  /// when the month and status filters did not change.
  Future<void> _openCreate() async {
    final result = await context.push<({DateTime month, String message})>(
      Routes.leaveCreate,
    );
    if (!mounted || result == null) return;
    final now = DateTime.now();
    setState(() {
      _status = LeaveStatusFilter.all;
      _month = DateTime(now.year, now.month);
    });
    await ref
        .read(leaveRequestsProvider.notifier)
        .setQuery(
          LeaveQuery(month: _month, status: _status.status),
          force: true,
        );
    if (!mounted) return;
    // The server wrote the sentence; do not invent a local “berhasil”.
    if (result.message.trim().isNotEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(result.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final requests = ref.watch(leaveRequestsProvider);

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
              title: AppStrings.leavePageTitle,
              subtitle: AppStrings.leavePageSubtitle,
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
                  onRefresh: () =>
                      ref.read(leaveRequestsProvider.notifier).refresh(),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 22, 16, 110),
                    children: [
                      const LeaveBalanceCard(balance: null),
                      const SizedBox(height: 22),
                      LeaveFilterBar(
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
                      const SizedBox(height: 24),
                      const Text(
                        AppStrings.leaveRequestsTitle,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppPalette.ink,
                        ),
                      ),
                      const SizedBox(height: 12),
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
          tooltip: AppStrings.leaveAddRequest,
          elevation: 3,
          shape: const CircleBorder(),
          child: const Icon(Icons.add_rounded, size: 30),
        ),
      ),
    );
  }

  List<Widget> _buildList(AsyncValue<List<LeaveRequest>> requests) {
    return requests.when(
      loading: () => const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 36),
          child: Center(child: CircularProgressIndicator()),
        ),
      ],
      error: (error, _) => [
        _ErrorBlock(
          message: failureMessage(error),
          onRetry: () => ref.read(leaveRequestsProvider.notifier).refresh(),
        ),
      ],
      data: (items) {
        if (items.isEmpty) {
          return const [
            Padding(
              padding: EdgeInsets.symmetric(vertical: 36),
              child: Center(
                child: Text(
                  AppStrings.leaveEmpty,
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
            LeaveRequestCard(
              request: items[i],
              onTap: () => context.push(Routes.leaveDetailPath(items[i].id)),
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
