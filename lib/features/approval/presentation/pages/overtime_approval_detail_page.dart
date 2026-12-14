import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/error/error_mapper.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../../../core/widgets/approval_status_row.dart';
import '../../../../core/widgets/confirm_approval.dart';
import '../../../../core/widgets/detail_widgets.dart';
import '../../../leave/leave_providers.dart';
import '../../../overtime/domain/entities/overtime_request.dart';
import '../../../overtime/overtime_providers.dart';
import '../../../overtime/presentation/widgets/overtime_widgets.dart';
import '../../approval_providers.dart';
import '../../domain/entities/pending_overtime_approval.dart';
import '../widgets/approval_widgets.dart';

/// Overtime detail shown to an approver, with the Setujui / Tolak actions.
class OvertimeApprovalDetailPage extends ConsumerStatefulWidget {
  const OvertimeApprovalDetailPage({
    required this.documentId,
    this.preview,
    this.readOnly = false,
    super.key,
  });

  final String documentId;

  /// The queue row that opened this page; it carries the `historyId`, so the
  /// page can decide before the detail request finishes.
  final PendingOvertimeApproval? preview;

  /// True when the page was opened from Riwayat. The decision is already made,
  /// so the note field and the actions are hidden.
  final bool readOnly;

  @override
  ConsumerState<OvertimeApprovalDetailPage> createState() =>
      _OvertimeApprovalDetailPageState();
}

class _OvertimeApprovalDetailPageState
    extends ConsumerState<OvertimeApprovalDetailPage> {
  final _note = TextEditingController();
  final _noteFocus = FocusNode();
  bool _busy = false;
  bool _noteMissing = false;
  String? _downloading;

  @override
  void dispose() {
    _note.dispose();
    _noteFocus.dispose();
    super.dispose();
  }

  PendingOvertimeApproval? _queueRow(List<PendingOvertimeApproval> pending) {
    for (final item in pending) {
      if (item.documentId == widget.documentId) return item;
    }
    return widget.preview;
  }

  Future<void> _approve(String historyId) async {
    if (_busy) return;
    final confirmed = await confirmApprovalDecision(context, approve: true);
    if (!mounted || !confirmed) return;
    final notes = _note.text.trim();
    await _decide(
      historyId,
      approve: true,
      notes: notes.isEmpty ? null : notes,
    );
  }

  Future<void> _reject(String historyId) async {
    if (_busy) return;
    final notes = _note.text.trim();
    if (notes.isEmpty) {
      setState(() => _noteMissing = true);
      _noteFocus.requestFocus();
      _showMessage(AppStrings.approvalNoteMissing);
      return;
    }
    final confirmed = await confirmApprovalDecision(context, approve: false);
    if (!mounted || !confirmed) return;
    await _decide(historyId, approve: false, notes: notes);
  }

  Future<void> _decide(
    String historyId, {
    required bool approve,
    String? notes,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final repository = ref.read(approvalRepositoryProvider);
      final result = approve
          ? await repository.approve(historyId, notes: notes)
          : await repository.reject(historyId, notes: notes);
      if (!mounted) return;

      ref.invalidate(pendingOvertimeApprovalsProvider);
      ref.invalidate(approvalHistoryProvider);
      ref.invalidate(overtimeDetailProvider(widget.documentId));

      if (result.message.trim().isNotEmpty) _showMessage(result.message);
      context.pop();
    } on Failure catch (error) {
      if (mounted) _showMessage(error.message);
    } on Object {
      if (mounted) _showMessage(AppStrings.unknown);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _download(OvertimeAttachment attachment) async {
    if (_downloading != null) return;
    setState(() => _downloading = attachment.name);
    try {
      final saved = await ref
          .read(approvalAttachmentDownloaderProvider)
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
    final topInset = MediaQuery.paddingOf(context).top;
    final detail = ref.watch(overtimeDetailProvider(widget.documentId));
    final pending =
        ref.watch(pendingOvertimeApprovalsProvider).value ?? const [];
    final queueRow = _queueRow(pending);
    final historyId = queueRow?.historyId;
    final preview = widget.preview;
    final role = ref.watch(approverRoleProvider);
    final isHr =
        role == ApproverRole.hr ||
        (queueRow?.stepLevel ?? preview?.stepLevel) == 3;
    final canDecide = !widget.readOnly && historyId != null;
    final showNoteInput = !widget.readOnly;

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
              title: AppStrings.approvalOvertimeDetailTitle,
              subtitle: AppStrings.approvalOvertimeDetailSubtitle,
              topInset: topInset,
              subtitleIndent: false,
              onBack: () => _back(context),
            ),
            Expanded(
              child: detail.when(
                loading: () => preview == null
                    ? const Center(child: CircularProgressIndicator())
                    : _OvertimeApprovalBody(
                        request: _requestFromPreview(preview),
                        requesterName: preview.requesterName,
                        approvals: const [],
                        note: _note,
                        noteFocus: _noteFocus,
                        noteLabel: isHr
                            ? AppStrings.approvalNoteHr
                            : AppStrings.approvalNoteAtasan,
                        noteMissing: _noteMissing,
                        onNoteChanged: _clearNoteError,
                        showNoteInput: showNoteInput,
                        downloading: _downloading,
                        onDownload: _download,
                      ),
                error: (error, _) => preview == null
                    ? _ErrorBlock(
                        message: failureMessage(error),
                        onRetry: () => ref.invalidate(
                          overtimeDetailProvider(widget.documentId),
                        ),
                      )
                    : _OvertimeApprovalBody(
                        request: _requestFromPreview(preview),
                        requesterName: preview.requesterName,
                        approvals: const [],
                        note: _note,
                        noteFocus: _noteFocus,
                        noteLabel: isHr
                            ? AppStrings.approvalNoteHr
                            : AppStrings.approvalNoteAtasan,
                        noteMissing: _noteMissing,
                        onNoteChanged: _clearNoteError,
                        showNoteInput: showNoteInput,
                        downloading: _downloading,
                        onDownload: _download,
                      ),
                data: (value) => _OvertimeApprovalBody(
                  request: value.request,
                  requesterName:
                      queueRow?.requesterName ??
                      preview?.requesterName ??
                      AppStrings.leaveRequesterFallback,
                  approvals: widget.readOnly ? value.approvals : const [],
                  note: _note,
                  noteFocus: _noteFocus,
                  noteLabel: isHr
                      ? AppStrings.approvalNoteHr
                      : AppStrings.approvalNoteAtasan,
                  noteMissing: _noteMissing,
                  onNoteChanged: _clearNoteError,
                  showNoteInput: showNoteInput,
                  downloading: _downloading,
                  onDownload: _download,
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: canDecide
            ? ApprovalDecisionBar(
                busy: _busy,
                onApprove: () => _approve(historyId),
                onReject: () => _reject(historyId),
              )
            : null,
      ),
    );
  }

  void _clearNoteError() {
    if (_noteMissing) setState(() => _noteMissing = false);
  }

  static OvertimeRequest _requestFromPreview(PendingOvertimeApproval preview) {
    return OvertimeRequest(
      id: preview.documentId,
      status: OvertimeStatus.pending,
      date: preview.overtimeDate,
      title: preview.title,
      duration: preview.duration,
      breakDuration: preview.breakDuration,
      afterWorkDuration: preview.afterWorkDuration,
      afterBreakDuration: preview.afterBreakDuration,
      beforeWorkDuration: preview.beforeWorkDuration,
      beforeBreakDuration: preview.beforeBreakDuration,
      reason: preview.reason,
      submittedAt: preview.submittedAt,
      attachments: [
        for (final attachment in preview.attachments)
          OvertimeAttachment(
            name: attachment.name,
            mimeType: attachment.mimeType,
            sizeBytes: attachment.sizeBytes,
            url: attachment.url,
          ),
      ],
    );
  }

  static void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.approvalOvertime);
    }
  }
}

class _OvertimeApprovalBody extends StatelessWidget {
  const _OvertimeApprovalBody({
    required this.request,
    required this.requesterName,
    required this.approvals,
    required this.note,
    required this.noteFocus,
    required this.noteLabel,
    required this.noteMissing,
    required this.onNoteChanged,
    required this.showNoteInput,
    required this.downloading,
    required this.onDownload,
  });

  final OvertimeRequest request;
  final String requesterName;
  final List<OvertimeApproval> approvals;
  final TextEditingController note;
  final FocusNode noteFocus;
  final String noteLabel;
  final bool noteMissing;
  final VoidCallback onNoteChanged;
  final bool showNoteInput;
  final String? downloading;
  final ValueChanged<OvertimeAttachment> onDownload;

  @override
  Widget build(BuildContext context) {
    final title = request.title.trim().isEmpty
        ? AppStrings.overtimeFallbackTitle
        : request.title;
    final reason = request.reason.trim().isEmpty
        ? AppStrings.overtimeEmptyValue
        : request.reason;
    final submittedAt = request.submittedAt ?? request.date;

    return SafeArea(
      top: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 28),
        children: [
          DetailCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    AppStrings.formatDate(submittedAt),
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: AppPalette.muted,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Center(
                  child: Text(
                    title,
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
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    requesterName,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                      color: AppPalette.muted,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Divider(height: 1, color: AppPalette.cardBorder),
                const SizedBox(height: 14),
                const DetailSectionTitle(AppStrings.approvalInfoSection),
                const SizedBox(height: 6),
                DetailInfoTable(
                  entries: [
                    DetailInfoEntry(
                      icon: Icons.calendar_today_outlined,
                      label: AppStrings.overtimeDateRowLabel,
                      value: AppStrings.formatDate(request.date),
                    ),
                    if (request.afterWorkDuration > Duration.zero)
                      DetailInfoEntry(
                        icon: Icons.schedule_rounded,
                        label: AppStrings.overtimeAfterScheduleRowLabel,
                        value: request.afterWorkLabel,
                      ),
                    if (request.afterWorkDuration > Duration.zero)
                      DetailInfoEntry(
                        icon: Icons.schedule_rounded,
                        label: AppStrings.overtimeBreakLabel,
                        value: request.afterBreakLabel,
                      ),
                    if (request.beforeWorkDuration > Duration.zero)
                      DetailInfoEntry(
                        icon: Icons.schedule_rounded,
                        label: AppStrings.overtimeBeforeScheduleRowLabel,
                        value: request.beforeWorkLabel,
                      ),
                    if (request.beforeWorkDuration > Duration.zero)
                      DetailInfoEntry(
                        icon: Icons.schedule_rounded,
                        label: AppStrings.overtimeBreakLabel,
                        value: request.beforeBreakLabel,
                      ),
                    DetailInfoEntry(
                      icon: Icons.person_rounded,
                      label: AppStrings.overtimeTitleLabel,
                      value: request.title.trim().isEmpty
                          ? AppStrings.overtimeEmptyValue
                          : request.title,
                    ),
                    DetailInfoEntry(
                      icon: Icons.notes_rounded,
                      label: AppStrings.overtimeReasonRowLabel,
                      value: reason,
                    ),
                  ],
                ),
                if (approvals.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  const Divider(height: 1, color: AppPalette.cardBorder),
                  const SizedBox(height: 14),
                  const DetailSectionTitle(AppStrings.approvalHistorySection),
                  const SizedBox(height: 8),
                  for (final approval in approvals)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: ApprovalStatusRow(
                        icon: approval.status.icon,
                        statusLabel: approval.status.approvalLabel,
                        statusColor: approval.status.approvalColor,
                        statusBackground: approval.status.approvalSurface,
                        decidedAt: approval.decidedAt,
                        approverName: approval.approverName,
                        note: approval.note,
                      ),
                    ),
                ],
                const SizedBox(height: 14),
                const Divider(height: 1, color: AppPalette.cardBorder),
                const SizedBox(height: 14),
                const Row(
                  children: [
                    DetailSectionTitle(AppStrings.overtimeAttachmentSection),
                    SizedBox(width: 5),
                    Text(
                      AppStrings.approvalAttachmentOptional,
                      style: TextStyle(fontSize: 11, color: AppPalette.faint),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (request.attachments.isEmpty)
                  const Text(
                    AppStrings.leaveNoAttachment,
                    style: TextStyle(fontSize: 12.5, color: AppPalette.muted),
                  )
                else
                  for (var i = 0; i < request.attachments.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    DetailAttachmentRow(
                      name: request.attachments[i].name,
                      isPdf: request.attachments[i].isPdf,
                      isDownloading: downloading == request.attachments[i].name,
                      onDownload: () => onDownload(request.attachments[i]),
                    ),
                  ],
              ],
            ),
          ),
          if (showNoteInput) ...[
            const SizedBox(height: 20),
            ApprovalNoteField(
              controller: note,
              focusNode: noteFocus,
              label: noteLabel,
              missing: noteMissing,
              onChanged: onNoteChanged,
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
