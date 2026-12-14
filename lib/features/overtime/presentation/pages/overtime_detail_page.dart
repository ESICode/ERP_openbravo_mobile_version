import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/error/error_mapper.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/services/document_saver.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../../../core/widgets/approval_status_row.dart';
import '../../../profile/presentation/state/profile_controller.dart';
import '../../domain/entities/overtime_request.dart';
import '../../overtime_providers.dart';
import '../../services/overtime_document_service.dart';
import '../widgets/overtime_widgets.dart';

/// Detail view for one overtime request.
///
/// The card mirrors the mock: the centered title, the request details, the
/// approval block and the supporting attachments. The document and its approval
/// chain come from the API; download builds a PDF with the same data.
class OvertimeDetailPage extends ConsumerStatefulWidget {
  const OvertimeDetailPage({required this.id, super.key});

  final String id;

  @override
  ConsumerState<OvertimeDetailPage> createState() => _OvertimeDetailPageState();
}

class _OvertimeDetailPageState extends ConsumerState<OvertimeDetailPage> {
  bool _downloading = false;

  /// Name of the attachment currently being saved, or `null`.
  String? _downloadingAttachment;

  /// `Nama lengkap` from Informasi pribadi, used in the generated PDF.
  String get _employeeName => ref.read(profileFullNameProvider);

  Future<void> _download(
    OvertimeRequest request,
    List<OvertimeApproval> approvals,
  ) async {
    if (_downloading) return;
    setState(() => _downloading = true);

    try {
      final bytes = await OvertimeDocumentService.instance.buildDetailPdf(
        request,
        approvals: approvals,
        employeeName: _employeeName,
      );
      final saved = await DocumentSaver.instance.save(
        bytes: bytes,
        name: 'Detail_Pengajuan_Lembur_${request.id}',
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
      if (mounted) setState(() => _downloading = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _downloadAttachment(OvertimeAttachment attachment) async {
    if (_downloadingAttachment != null) return;
    setState(() => _downloadingAttachment = attachment.name);

    try {
      final saved = await ref
          .read(overtimeAttachmentDownloaderProvider)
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

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final detail = ref.watch(overtimeDetailProvider(widget.id));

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
              title: AppStrings.overtimeDetailTitle,
              subtitle: AppStrings.overtimeDetailSubtitle,
              topInset: topInset,
              subtitleIndent: false,
              onBack: () => _back(context),
            ),
            Expanded(
              child: detail.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => _ErrorBlock(
                  message: failureMessage(error),
                  onRetry: () =>
                      ref.invalidate(overtimeDetailProvider(widget.id)),
                ),
                data: (value) {
                  final note = _latestNote(value.approvals);
                  return SafeArea(
                    top: false,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
                      children: [
                        _DetailCard(
                          request: value.request,
                          downloadingAttachment: _downloadingAttachment,
                          onDownloadAttachment: _downloadAttachment,
                        ),
                        const SizedBox(height: 18),
                        const _SectionTitle(AppStrings.overtimeApprovalSection),
                        const SizedBox(height: 4),
                        OvertimeApprovalList(approvals: value.approvals),
                        if (note != null) ...[
                          const SizedBox(height: 18),
                          const _SectionTitle(AppStrings.overtimeNoteSection),
                          const SizedBox(height: 8),
                          _NoteBlock(note: note),
                        ],
                        const SizedBox(height: 21),
                        OvertimeDownloadButton(
                          isDownloading: _downloading,
                          onPressed: () =>
                              _download(value.request, value.approvals),
                        ),
                      ],
                    ),
                  );
                },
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
      context.go(Routes.overtime);
    }
  }

  /// Latest real approver note, or `null` when every note is automatic.
  static String? _latestNote(List<OvertimeApproval> approvals) {
    for (final approval in approvals.reversed) {
      final note = approval.note?.trim() ?? '';
      if (note.isNotEmpty && !isAutomaticApprovalNote(note)) return note;
    }
    return null;
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({
    required this.request,
    required this.downloadingAttachment,
    required this.onDownloadAttachment,
  });

  final OvertimeRequest request;
  final String? downloadingAttachment;
  final ValueChanged<OvertimeAttachment> onDownloadAttachment;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            AppStrings.overtimeDetailCardTitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              height: 1.2,
              color: AppPalette.ink,
            ),
          ),
          const SizedBox(height: 20),
          const _SectionTitle(AppStrings.overtimeInfoSection),
          const SizedBox(height: 4),
          OvertimeInfoTable(
            entries: [
              OvertimeInfoEntry(
                icon: Icons.calendar_today_rounded,
                label: AppStrings.overtimeDateRowLabel,
                value: AppStrings.formatDate(request.date),
              ),
              if (request.afterWorkDuration > Duration.zero)
                OvertimeInfoEntry(
                  icon: Icons.schedule_rounded,
                  label: AppStrings.overtimeAfterScheduleRowLabel,
                  value: request.afterWorkLabel,
                ),
              if (request.afterWorkDuration > Duration.zero)
                OvertimeInfoEntry(
                  icon: Icons.schedule_rounded,
                  label: AppStrings.overtimeBreakLabel,
                  value: request.afterBreakLabel,
                ),
              if (request.beforeWorkDuration > Duration.zero)
                OvertimeInfoEntry(
                  icon: Icons.schedule_rounded,
                  label: AppStrings.overtimeBeforeScheduleRowLabel,
                  value: request.beforeWorkLabel,
                ),
              if (request.beforeWorkDuration > Duration.zero)
                OvertimeInfoEntry(
                  icon: Icons.schedule_rounded,
                  label: AppStrings.overtimeBreakLabel,
                  value: request.beforeBreakLabel,
                ),
              OvertimeInfoEntry(
                icon: Icons.person_rounded,
                label: AppStrings.overtimeTitleLabel,
                value: request.title,
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, thickness: 1, color: AppPalette.cardBorder),
          const SizedBox(height: 12),
          const _SectionTitle(AppStrings.overtimeReasonRowLabel),
          const SizedBox(height: 6),
          Text(
            request.reason.isEmpty
                ? AppStrings.overtimeEmptyValue
                : request.reason,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              height: 1.5,
              color: AppPalette.muted,
            ),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, thickness: 1, color: AppPalette.cardBorder),
          const SizedBox(height: 12),
          const Text.rich(
            TextSpan(
              text: AppStrings.overtimeAttachmentSection,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppPalette.ink,
              ),
              children: [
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
          const SizedBox(height: 6),
          if (request.attachments.isEmpty)
            const Text(
              AppStrings.leaveNoAttachment,
              style: TextStyle(fontSize: 12.5, color: AppPalette.muted),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (
                  var index = 0;
                  index < request.attachments.length;
                  index++
                ) ...[
                  if (index > 0) const SizedBox(height: 10),
                  OvertimeAttachmentRow(
                    attachment: request.attachments[index],
                    isDownloading:
                        downloadingAttachment ==
                        request.attachments[index].name,
                    onDownload: () =>
                        onDownloadAttachment(request.attachments[index]),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

/// Bordered box under the approval chain for a real approver note.
class _NoteBlock extends StatelessWidget {
  const _NoteBlock({required this.note});

  final String note;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppPalette.cardBorder),
      ),
      child: Text(
        note,
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
          height: 1.5,
          color: AppPalette.muted,
        ),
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
