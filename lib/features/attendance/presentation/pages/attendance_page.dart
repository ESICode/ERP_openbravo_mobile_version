import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/error/error_mapper.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../../../core/widgets/detail_widgets.dart';
import '../../attendance_providers.dart';
import '../../domain/entities/attendance_record.dart';
import '../widgets/attendance_widgets.dart';

/// Manual-attendance history for the signed-in employee.
///
/// The list is fetched per month from `GET /api/attendance/manual/my`. The
/// create form pops back with the month of the new request, which forces a
/// refetch even when the month filter did not change.
class AttendancePage extends ConsumerStatefulWidget {
  const AttendancePage({super.key});

  @override
  ConsumerState<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends ConsumerState<AttendancePage> {
  AttendanceStatusFilter _status = AttendanceStatusFilter.all;
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    // The provider survives navigation, so apply this page's default filters
    // before the first frame instead of keeping a cached query.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _applyFilters();
    });
  }

  void _applyFilters() {
    ref
        .read(attendanceListProvider.notifier)
        .setQuery(AttendanceQuery(month: _month, status: _status.status));
  }

  Future<void> _openCreate() async {
    final result = await context.push<({DateTime month, String message})>(
      Routes.attendanceCreate,
    );
    if (!mounted || result == null) return;

    // The new request is pending and belongs to the current month, so clear the
    // status filter and return the history to today. Otherwise a previous
    // month or a "Disetujui" filter would hide the row the user just created.
    final now = DateTime.now();
    setState(() {
      _status = AttendanceStatusFilter.all;
      _month = DateTime(now.year, now.month);
    });
    await ref
        .read(attendanceListProvider.notifier)
        .setQuery(
          AttendanceQuery(month: _month, status: _status.status),
          force: true,
        );
    if (!mounted) return;
    if (result.message.trim().isNotEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(result.message)));
    }
  }

  Future<void> _showDetails(AttendanceRecord record) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
          child: _AttendanceDetails(record: record),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final records = ref.watch(attendanceListProvider);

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
              title: AppStrings.attendancePageTitle,
              subtitle: AppStrings.attendancePageSubtitle,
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
                      ref.read(attendanceListProvider.notifier).refresh(),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(24, 22, 24, 110),
                    children: [
                      AttendanceFilterBar(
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
                        AppStrings.attendanceHistoryTitle,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                          color: AppPalette.ink,
                        ),
                      ),
                      const SizedBox(height: 11),
                      ..._buildList(records),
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
          tooltip: AppStrings.attendanceNewRequest,
          elevation: 3,
          shape: const CircleBorder(),
          child: const Icon(Icons.add_rounded, size: 30),
        ),
      ),
    );
  }

  List<Widget> _buildList(AsyncValue<List<AttendanceRecord>> records) {
    return records.when(
      loading: () => const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 36),
          child: Center(child: CircularProgressIndicator()),
        ),
      ],
      error: (error, _) => [
        _ErrorBlock(
          message: failureMessage(error),
          onRetry: () => ref.read(attendanceListProvider.notifier).refresh(),
        ),
      ],
      data: (items) {
        if (items.isEmpty) {
          return const [
            Padding(
              padding: EdgeInsets.symmetric(vertical: 36),
              child: Center(
                child: Text(
                  AppStrings.attendanceEmpty,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppPalette.muted),
                ),
              ),
            ),
          ];
        }

        return [
          for (var index = 0; index < items.length; index++) ...[
            if (index > 0) const SizedBox(height: 12),
            AttendanceRecordCard(
              record: items[index],
              onTap: () => _showDetails(items[index]),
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

/// Bottom sheet opened from a manual-attendance card.
class _AttendanceDetails extends ConsumerStatefulWidget {
  const _AttendanceDetails({required this.record});

  final AttendanceRecord record;

  @override
  ConsumerState<_AttendanceDetails> createState() => _AttendanceDetailsState();
}

class _AttendanceDetailsState extends ConsumerState<_AttendanceDetails> {
  String? _downloading;

  AttendanceRecord get record => widget.record;

  Future<void> _download(AttendanceAttachment attachment) async {
    if (_downloading != null) return;
    setState(() => _downloading = attachment.name);
    try {
      final saved = await ref
          .read(attendanceAttachmentDownloaderProvider)
          .download(
            name: attachment.name,
            url: attachment.url,
            path: attachment.path,
            bytes: attachment.bytes,
          );
      if (!mounted) return;
      _showMessage(
        saved
            ? AppStrings.leaveDownloadSuccess
            : AppStrings.leaveDownloadFailed,
      );
    } on Object {
      if (mounted) _showMessage(AppStrings.leaveDownloadFailed);
    } finally {
      if (mounted) setState(() => _downloading = null);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    // A 00:00 clock is the "not filled" sentinel: hide it and its reason.
    final jamMasuk = attendanceClockIsSet(record.jamMasuk)
        ? record.jamMasuk
        : null;
    final jamKeluar = attendanceClockIsSet(record.jamKeluar)
        ? record.jamKeluar
        : null;
    final reasonIn = jamMasuk == null
        ? ''
        : (record.catatanMasuk.trim().isNotEmpty
              ? record.catatanMasuk.trim()
              : record.reason.trim());
    final reasonOut = jamKeluar == null ? '' : record.catatanKeluar.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                AppStrings.attendanceDetailTitle,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppPalette.ink,
                ),
              ),
            ),
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              tooltip: AppStrings.cancel,
              icon: const Icon(Icons.close_rounded),
              color: AppPalette.muted,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(
                AppStrings.formatDate(record.date),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppPalette.ink,
                ),
              ),
            ),
            const SizedBox(width: 10),
            AttendanceStatusPill(status: record.status),
          ],
        ),
        const SizedBox(height: 16),
        const Divider(height: 1, color: AppPalette.cardBorder),
        const SizedBox(height: 14),
        if (jamMasuk != null)
          _SheetLine(
            label: AppStrings.attendanceInPrefix,
            value: AppStrings.attendanceClockLabel(
              AppStrings.formatClock(jamMasuk),
            ),
          ),
        if (jamMasuk != null && jamKeluar != null) const SizedBox(height: 10),
        if (jamKeluar != null)
          _SheetLine(
            label: AppStrings.attendanceOutPrefix,
            value: AppStrings.attendanceClockLabel(
              AppStrings.formatClock(jamKeluar),
            ),
          ),
        if (reasonIn.isNotEmpty) ...[
          const SizedBox(height: 16),
          _SheetReason(
            label: AppStrings.attendanceFormInReasonLabel,
            value: reasonIn,
          ),
        ],
        if (reasonOut.isNotEmpty) ...[
          const SizedBox(height: 12),
          _SheetReason(
            label: AppStrings.attendanceFormOutReasonLabel,
            value: reasonOut,
          ),
        ],
        if (record.attachments.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppPalette.cardBorder),
          const SizedBox(height: 14),
          const DetailSectionTitle(AppStrings.attendanceAttachmentSection),
          const SizedBox(height: 10),
          for (var i = 0; i < record.attachments.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            DetailAttachmentRow(
              name: record.attachments[i].name,
              isPdf: record.attachments[i].isPdf,
              isDownloading: _downloading == record.attachments[i].name,
              onDownload: () => _download(record.attachments[i]),
            ),
          ],
        ],
        const SizedBox(height: 16),
        const Divider(height: 1, color: AppPalette.cardBorder),
        const SizedBox(height: 10),
        Row(
          children: [
            Icon(
              record.status == AttendanceStatus.approved
                  ? Icons.check_circle_outline_rounded
                  : Icons.error_rounded,
              size: 15,
              color: record.status == AttendanceStatus.approved
                  ? AppPalette.success
                  : const Color(0xFFF5D175),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                attendanceFooterText(record),
                style: const TextStyle(
                  fontSize: 11.5,
                  height: 1.4,
                  color: AppPalette.muted,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SheetLine extends StatelessWidget {
  const _SheetLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: AppPalette.muted,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppPalette.ink,
          ),
        ),
      ],
    );
  }
}

class _SheetReason extends StatelessWidget {
  const _SheetReason({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: AppPalette.faint,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            height: 1.45,
            color: AppPalette.ink,
          ),
        ),
      ],
    );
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
