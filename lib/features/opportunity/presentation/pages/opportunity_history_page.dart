import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../domain/entities/opportunity.dart';
import '../../opportunity_providers.dart';
import '../widgets/opportunity_widgets.dart';

/// History of the signed-in user's sales opportunities.
///
/// The rows come from [opportunityRepositoryProvider], backed by the encrypted
/// on-device database. The status, period and search filters are applied
/// locally, and the period defaults to the month of the newest row so the list
/// opens on something visible.
class OpportunityHistoryPage extends ConsumerStatefulWidget {
  const OpportunityHistoryPage({super.key});

  @override
  ConsumerState<OpportunityHistoryPage> createState() =>
      _OpportunityHistoryPageState();
}

class _OpportunityHistoryPageState
    extends ConsumerState<OpportunityHistoryPage> {
  final TextEditingController _search = TextEditingController();

  OpportunityStatusFilter _status = OpportunityStatusFilter.all;
  DateTime? _month;
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _openCreate() async {
    final saved = await context.push<bool>(Routes.opportunityCreate);
    if (!mounted) return;

    // The form writes through the shared repository, so the cached lists have
    // to be dropped before the history and pickers can see the new rows.
    ref.invalidate(opportunityHistoryProvider);
    ref.invalidate(opportunityPartnersProvider);
    ref.invalidate(opportunityContactsProvider);

    if (saved ?? false) {
      setState(() {
        _status = OpportunityStatusFilter.all;
        _query = '';
        _search.clear();
        _month = DateTime(DateTime.now().year, DateTime.now().month);
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text(AppStrings.opportunitySaved)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final history = ref.watch(opportunityHistoryProvider);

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
              title: AppStrings.opportunityHistoryTitle,
              subtitle: AppStrings.opportunityHistorySubtitle,
              topInset: topInset,
              titleSize: 22,
              subtitleIndent: false,
              onBack: () => _back(context),
            ),
            Expanded(
              child: SafeArea(
                top: false,
                child: history.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: AppPalette.accent),
                  ),
                  error: (error, _) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        error.toString(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppPalette.muted,
                        ),
                      ),
                    ),
                  ),
                  data: _buildList,
                ),
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: _openCreate,
          backgroundColor: AppPalette.accent,
          foregroundColor: Colors.white,
          tooltip: AppStrings.opportunityAdd,
          elevation: 3,
          shape: const CircleBorder(),
          child: const Icon(Icons.add_rounded, size: 30),
        ),
      ),
    );
  }

  Widget _buildList(List<Opportunity> rows) {
    // Newest first, so the first row defines the default period.
    final month =
        _month ??
        (rows.isEmpty
            ? DateTime(DateTime.now().year, DateTime.now().month)
            : DateTime(rows.first.createdAt.year, rows.first.createdAt.month));
    final query = _query.trim().toLowerCase();
    final visible = [
      for (final row in rows)
        if (row.createdAt.year == month.year &&
            row.createdAt.month == month.month &&
            (_status.status == null || row.status == _status.status) &&
            (query.isEmpty ||
                row.name.toLowerCase().contains(query) ||
                row.partnerName.toLowerCase().contains(query) ||
                row.code.toLowerCase().contains(query)))
          row,
    ];

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 110),
      children: [
        OpportunitySearchInput(
          controller: _search,
          onChanged: (value) => setState(() => _query = value),
        ),
        const SizedBox(height: 20),
        OpportunityFilterBar(
          status: _status,
          month: month,
          onStatusChanged: (status) => setState(() => _status = status),
          onMonthChanged: (picked) => setState(() => _month = picked),
        ),
        const SizedBox(height: 20),
        if (visible.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 36),
            child: Text(
              AppStrings.opportunityEmpty,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppPalette.muted),
            ),
          )
        else
          for (var index = 0; index < visible.length; index++) ...[
            if (index > 0) const SizedBox(height: 12),
            OpportunityCard(
              opportunity: visible[index],
              onTap: () =>
                  context.push(Routes.opportunityDetailPath(visible[index].id)),
            ),
          ],
      ],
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
