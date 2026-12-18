import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../domain/entities/purchase_request.dart';
import '../../procurement_providers.dart';
import '../widgets/procurement_widgets.dart';

/// History of the signed-in user's local purchase requests.
///
/// The rows live in the encrypted on-device database, so the status, period
/// and search filters are applied locally. The period defaults to the month of
/// the newest row so the list opens on something visible.
class PurchaseRequestPage extends ConsumerStatefulWidget {
  const PurchaseRequestPage({super.key});

  @override
  ConsumerState<PurchaseRequestPage> createState() =>
      _PurchaseRequestPageState();
}

class _PurchaseRequestPageState extends ConsumerState<PurchaseRequestPage> {
  final TextEditingController _search = TextEditingController();

  PurchaseRequestStatusFilter _status = PurchaseRequestStatusFilter.all;
  DateTime? _month;
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _openCreate() async {
    final saved = await context.push<PurchaseRequest>(
      Routes.purchaseRequestCreate,
    );
    if (!mounted || saved == null) return;
    setState(() {
      _status = PurchaseRequestStatusFilter.all;
      _query = '';
      _search.clear();
      _month = DateTime(saved.createdAt.year, saved.createdAt.month);
    });
    _showMessage(AppStrings.purchaseRequestSaved);
  }

  Future<void> _openDetail(String id) async {
    final deleted = await context.push<bool>(
      Routes.purchaseRequestDetailPath(id),
    );
    if (!mounted || !(deleted ?? false)) return;
    _showMessage(AppStrings.purchaseRequestDeleted);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final requests = ref.watch(purchaseRequestsProvider);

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
              title: AppStrings.purchaseRequestPageTitle,
              subtitle: AppStrings.purchaseRequestPageSubtitle,
              topInset: topInset,
              titleSize: 22,
              subtitleIndent: false,
              onBack: () => _back(context),
            ),
            Expanded(
              child: SafeArea(
                top: false,
                bottom: false,
                child: requests.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: AppPalette.accent),
                  ),
                  error: (error, _) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            error.toString(),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppPalette.muted,
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextButton(
                            onPressed: () =>
                                ref.invalidate(purchaseRequestsProvider),
                            child: const Text(AppStrings.tryAgain),
                          ),
                        ],
                      ),
                    ),
                  ),
                  data: _buildList,
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: _CreateRequestBar(onTap: _openCreate),
      ),
    );
  }

  Widget _buildList(List<PurchaseRequest> rows) {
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
                row.number.toLowerCase().contains(query) ||
                row.description.toLowerCase().contains(query) ||
                row.title.toLowerCase().contains(query)))
          row,
    ];

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      children: [
        PurchaseSearchInput(
          controller: _search,
          hint: AppStrings.purchaseRequestSearchHint,
          onChanged: (value) => setState(() => _query = value),
        ),
        const SizedBox(height: 18),
        PurchaseFilterBar<PurchaseRequestStatusFilter>(
          status: _status,
          statusValues: PurchaseRequestStatusFilter.values,
          statusLabel: (value) => value.label,
          month: month,
          onStatusChanged: (status) => setState(() => _status = status),
          onMonthChanged: (picked) => setState(() => _month = picked),
        ),
        const SizedBox(height: 18),
        if (visible.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 36),
            child: Text(
              AppStrings.purchaseRequestEmpty,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppPalette.muted),
            ),
          )
        else
          for (var index = 0; index < visible.length; index++) ...[
            if (index > 0) const SizedBox(height: 12),
            PurchaseRequestCard(
              request: visible[index],
              onTap: () => _openDetail(visible[index].id),
            ),
          ],
      ],
    );
  }

  static void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.more);
    }
  }
}

class _CreateRequestBar extends StatelessWidget {
  const _CreateRequestBar({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Container(
      color: Colors.white,
      padding: EdgeInsets.fromLTRB(16, 10, 16, 12 + bottomInset),
      child: FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          backgroundColor: AppPalette.accent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: const Text(
          AppStrings.purchaseRequestCreateButton,
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
