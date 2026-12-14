import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/error/error_mapper.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/services/attachment_downloader.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../../../core/widgets/approval_status_row.dart';
import '../../../../core/widgets/detail_widgets.dart';
import '../../../profile/presentation/state/profile_controller.dart';
import '../../domain/entities/leave_request.dart';
import '../../leave_providers.dart';
import '../../services/leave_document_service.dart';
import '../widgets/leave_widgets.dart';

/// Detail view for one leave or permission request.
///
/// The document and its approval chain come from the API. The bottom button
/// builds a PDF from the same data; the lampiran button saves an attachment,
/// either from the server URL or from a file picked on this device.
class LeaveDetailPage extends ConsumerStatefulWidget {
  const LeaveDetailPage({required this.id, super.key});

  final String id;

  @override
  ConsumerState<LeaveDetailPage> createState() => _LeaveDetailPageState();
}

class _LeaveDetailPageState extends ConsumerState<LeaveDetailPage> {
  bool _downloadingDetail = false;

  /// Name of the attachment currently being saved, or `null`.
  String? _downloadingAttachment;

  /// `Nama lengkap` from Informasi pribadi, used in the generated PDF.
  String get _employeeName => ref.read(profileFullNameProvider);

  Future<void> _downloadDetail(
    LeaveRequest request,
    List<LeaveApproval> approvals,
  ) async {
    if (_downloadingDetail) return;
    setState(() => _downloadingDetail = true);

    try {
      final bytes = await LeaveDocumentService.instance.buildDetailPdf(
        request.copyWith(approvals: approvals),
        employeeName: _employeeName,
      );
      final saved = await LeaveDocumentService.instance.saveDocument(
        bytes: bytes,
        name: 'Detail_Pengajuan_Cuti_${request.id}',
        extension: 'pdf',
      );
      if (!mounted) return;
      _showMessage(
        saved == null
            ? AppStrings.leaveDownloadFailed
            : AppStrings.leaveDownloadSuccess,
      );
    } on Object {
      if (mounted) _showMessage(AppStrings.leaveDownloadFailed);
    } finally {
      if (mounted) setState(() => _downloadingDetail = false);
    }
  }

  Future<void> _downloadAttachment(LeaveAttachment attachment) async {
    if (_downloadingAttachment != null) return;
    setState(() => _downloadingAttachment = attachment.name);

    try {
      // A server attachment only needs its name: the middleware serves it from
      // `GET /api/files/{fileName}`. Only a completely nameless entry with no
      // bytes or device copy is unavailable.
      final fileName = AttachmentDownloader.resolveFileName(
        name: attachment.name,
        url: attachment.url,
      );
      if (attachment.bytes == null &&
          attachment.path == null &&
          fileName.isEmpty) {
        if (mounted) _showMessage(AppStrings.leaveAttachmentUnavailable);
        return;
      }

      final saved = await ref
          .read(leaveAttachmentDownloaderProvider)
          .download(
            name: attachment.name,
            url: attachment.url,
            bytes: attachment.bytes,
            path: attachment.path,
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
      if (mounted) setState(() => _downloadingAttachment = null);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final detail = ref.watch(leaveDetailProvider(widget.id));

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
              title: AppStrings.leaveDetailTitle,
              subtitle: AppStrings.leaveDetailSubtitle,
              topInset: topInset,
              subtitleIndent: false,
              onBack: () => _back(context),
            ),
            Expanded(
              child: detail.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => _ErrorBlock(
                  message: failureMessage(error),
                  onRetry: () => ref.invalidate(leaveDetailProvider(widget.id)),
                ),
                data: (value) => SafeArea(
                  top: false,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 22, 16, 28),
                    children: [
                      _DetailCard(
                        request: value.request,
                        approvals: value.approvals,
                        downloadingAttachment: _downloadingAttachment,
                        onDownloadAttachment: (attachment) =>
                            _downloadAttachment(attachment),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: detail.maybeWhen(
          data: (value) => _DownloadBar(
            isDownloading: _downloadingDetail,
            onPressed: () => _downloadDetail(value.request, value.approvals),
          ),
          orElse: () => null,
        ),
      ),
    );
  }

  static void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.leaveRequest);
    }
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({
    required this.request,
    required this.approvals,
    required this.downloadingAttachment,
    required this.onDownloadAttachment,
  });

  final LeaveRequest request;
  final List<LeaveApproval> approvals;
  final String? downloadingAttachment;
  final ValueChanged<LeaveAttachment> onDownloadAttachment;

  @override
  Widget build(BuildContext context) {
    final attachments = request.allAttachments;

    return DetailCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              AppStrings.formatDate(request.submittedAt),
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: AppPalette.muted,
              ),
            ),
          ),
          const SizedBox(height: 10),
          // The mock centers the request title under the submitted date, so the
          // card opens with the same big heading as the Slip Gaji detail.
          Align(
            alignment: Alignment.center,
            child: Text(
              request.title,
              textAlign: TextAlign.center,
              maxLines: 2,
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
          const DetailSectionTitle(AppStrings.leaveInfoSection),
          const SizedBox(height: 6),
          DetailInfoTable(
            entries: [
              DetailInfoEntry(
                icon: Icons.calendar_today_outlined,
                label: AppStrings.leaveStartDateLabel,
                value: AppStrings.formatDate(request.startDate),
              ),
              DetailInfoEntry(
                icon: Icons.calendar_today_outlined,
                label: AppStrings.leaveEndDateLabel,
                value: AppStrings.formatDate(request.endDate),
              ),
              DetailInfoEntry(
                icon: Icons.calendar_today_outlined,
                label: AppStrings.leaveTotalDaysLabel,
                value: '${request.totalDays} ${AppStrings.leaveDaysUnit}',
              ),
              DetailInfoEntry(
                icon: Icons.person_outline_rounded,
                label: AppStrings.leaveDelegationRowLabel,
                value: request.hasDelegation
                    ? request.delegation!
                    : AppStrings.leaveDelegationEmpty,
              ),
              DetailInfoEntry(
                icon: Icons.category_outlined,
                label: AppStrings.leaveTypeRowLabel,
                value: request.title,
              ),
              DetailInfoEntry(
                icon: Icons.person_outline_rounded,
                label: AppStrings.leaveReasonLabel,
                value: request.reason,
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppPalette.cardBorder),
          const SizedBox(height: 14),
          const DetailSectionTitle(AppStrings.leaveApprovalSection),
          const SizedBox(height: 10),
          _ApprovalList(approvals: approvals),
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppPalette.cardBorder),
          const SizedBox(height: 14),
          RichText(
            text: TextSpan(
              text: AppStrings.leaveAttachmentSection,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppPalette.ink,
              ),
              children: const [
                TextSpan(
                  text: ' ${AppStrings.leaveOptional}',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: AppPalette.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (attachments.isEmpty)
            const Text(
              AppStrings.leaveNoAttachment,
              style: TextStyle(fontSize: 12.5, color: AppPalette.muted),
            )
          else
            for (var i = 0; i < attachments.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              DetailAttachmentRow(
                name: attachments[i].name,
                isPdf: attachments[i].isPdf,
                isDownloading: downloadingAttachment == attachments[i].name,
                onDownload: () => onDownloadAttachment(attachments[i]),
              ),
            ],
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
        padding: const EdgeInsets.all(32),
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
              style: const TextStyle(fontSize: 13.5, color: AppPalette.muted),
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

/// One row per approver, in the icon → name → time order:
///
/// ```
/// (check)  Budi Santoso   10:15 - 26 Oktober 2026
/// ```
///
/// A thin line connects the icon circles, matching the overtime detail.
class _ApprovalList extends StatelessWidget {
  const _ApprovalList({required this.approvals});

  final List<LeaveApproval> approvals;

  @override
  Widget build(BuildContext context) {
    final rows = approvals.isEmpty
        ? const [
            LeaveApproval(
              approverName: AppStrings.leaveApproverFallback,
              status: LeaveStatus.pending,
            ),
          ]
        : approvals;

    return Stack(
      children: [
        // Thin timeline line from the first circle to the last one. The opaque
        // status badges hide it behind each icon.
        if (rows.length > 1)
          Positioned(
            left: 9.5,
            top: 18,
            bottom: 18,
            child: Container(
              key: const Key('leave-approval-timeline-line'),
              width: 1,
              color: AppPalette.fieldBorder,
            ),
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final row in rows)
              ApprovalStatusRow(
                icon: row.status.icon,
                iconSize: 12,
                statusLabel: row.status.approvalLabel,
                statusColor: row.status.approvalColor,
                statusBackground: row.status.approvalSurface,
                decidedAt: row.decidedAt,
                approverName: row.approverName,
                note: row.note,
              ),
          ],
        ),
      ],
    );
  }
}

class _DownloadBar extends StatelessWidget {
  const _DownloadBar({required this.isDownloading, required this.onPressed});

  final bool isDownloading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppPalette.cardBorder)),
        ),
        child: SizedBox(
          height: 52,
          child: FilledButton.icon(
            onPressed: isDownloading ? null : onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: AppPalette.accent,
              foregroundColor: Colors.white,
              disabledBackgroundColor: const Color(0x992F63FF),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            icon: isDownloading
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.download_rounded, size: 20),
            label: const Text(AppStrings.leaveDownload),
          ),
        ),
      ),
    );
  }
}
