import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/error/error_mapper.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/services/attachment_downloader.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../../../core/widgets/approval_status_row.dart';
import '../../../../core/widgets/confirm_approval.dart';
import '../../../../core/widgets/detail_widgets.dart';
import '../../../approval/presentation/widgets/approval_widgets.dart';
import '../../domain/entities/leave_request.dart';
import '../../domain/entities/pending_leave_approval.dart';
import '../../leave_providers.dart';
import '../widgets/leave_widgets.dart';

/// Leave detail shown to an approver, with the Setujui / Tolak actions.
class LeaveApprovalDetailPage extends ConsumerStatefulWidget {
  const LeaveApprovalDetailPage({
    required this.documentId,
    this.preview,
    this.readOnly = false,
    super.key,
  });

  final String documentId;

  /// The queue row that opened this page; it carries the `historyId` and the
  /// requester data, so the page can render before the detail request finishes.
  final PendingLeaveApproval? preview;

  /// True when the page was opened from Riwayat. The decision is already made,
  /// so the note field and the Setujui/Tolak actions are hidden.
  final bool readOnly;

  @override
  ConsumerState<LeaveApprovalDetailPage> createState() =>
      _LeaveApprovalDetailPageState();
}

class _LeaveApprovalDetailPageState
    extends ConsumerState<LeaveApprovalDetailPage> {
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

  /// The queue row for this document, falling back to the row that opened the
  /// page when the queue has already been refreshed.
  PendingLeaveApproval? _queueRow(List<PendingLeaveApproval> pending) {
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
      final repository = ref.read(leaveRepositoryProvider);
      final result = approve
          ? await repository.approve(historyId, notes: notes)
          : await repository.reject(historyId, notes: notes);
      if (!mounted) return;

      ref.invalidate(pendingLeaveApprovalsProvider);
      ref.invalidate(decidedLeaveApprovalsProvider);
      ref.invalidate(leaveDetailProvider(widget.documentId));
      ref.invalidate(isApproverProvider);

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

  Future<void> _download(LeaveAttachment attachment) async {
    if (_downloading != null) return;
    final fileName = AttachmentDownloader.resolveFileName(
      name: attachment.name,
      url: attachment.url,
    );
    if (attachment.bytes == null &&
        attachment.path == null &&
        fileName.isEmpty) {
      _showMessage(AppStrings.leaveAttachmentUnavailable);
      return;
    }
    setState(() => _downloading = attachment.name);
    try {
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
    final detail = ref.watch(leaveDetailProvider(widget.documentId));
    final pending = ref.watch(pendingLeaveApprovalsProvider).value ?? const [];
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
              title: AppStrings.approvalDetailTitle,
              subtitle: AppStrings.approvalDetailSubtitle,
              topInset: topInset,
              subtitleIndent: false,
              onBack: () => _back(context),
            ),
            Expanded(
              child: detail.when(
                loading: () => preview == null
                    ? const Center(child: CircularProgressIndicator())
                    : _ApprovalBody(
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
                error: (error, _) => _ErrorBlock(
                  message: failureMessage(error),
                  onRetry: () =>
                      ref.invalidate(leaveDetailProvider(widget.documentId)),
                ),
                data: (value) => _ApprovalBody(
                  request: value.request,
                  requesterName:
                      queueRow?.requesterName ??
                      preview?.requesterName ??
                      AppStrings.leaveRequesterFallback,
                  approvals: value.approvals,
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

  /// Keeps the requester visible while the detail request is in flight.
  static LeaveRequest _requestFromPreview(PendingLeaveApproval preview) {
    return LeaveRequest(
      id: preview.documentId,
      title: preview.displayTitle,
      status: LeaveStatus.pending,
      submittedAt: preview.submittedAt,
      startDate: preview.startDate,
      endDate: preview.endDate,
      totalDays: preview.totalDays,
      reason: preview.reason,
      delegation: preview.delegateName,
      attachments: preview.attachments,
    );
  }

  static void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.approvalLeave);
    }
  }
}

class _ApprovalBody extends StatelessWidget {
  const _ApprovalBody({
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

  final LeaveRequest request;
  final String requesterName;
  final List<LeaveApproval> approvals;
  final TextEditingController note;
  final FocusNode noteFocus;
  final String noteLabel;
  final bool noteMissing;
  final VoidCallback onNoteChanged;

  /// False on the Riwayat view, where the decision is already final.
  final bool showNoteInput;
  final String? downloading;
  final ValueChanged<LeaveAttachment> onDownload;

  @override
  Widget build(BuildContext context) {
    final title = request.title.trim().isEmpty
        ? AppStrings.leaveFallbackTitle
        : request.title;
    final reason = request.reason.trim().isEmpty ? '-' : request.reason;
    final attachments = request.allAttachments;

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
                    AppStrings.formatDate(request.submittedAt),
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
                      value: title,
                    ),
                    DetailInfoEntry(
                      icon: Icons.person_outline_rounded,
                      label: AppStrings.leaveReasonLabel,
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
                  _ApprovalTimeline(approvals: approvals),
                ],
                const SizedBox(height: 14),
                const Divider(height: 1, color: AppPalette.cardBorder),
                const SizedBox(height: 14),
                const Row(
                  children: [
                    DetailSectionTitle(AppStrings.leaveAttachmentSection),
                    SizedBox(width: 5),
                    Text(
                      AppStrings.approvalAttachmentOptional,
                      style: TextStyle(fontSize: 11, color: AppPalette.faint),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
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
                      isDownloading: downloading == attachments[i].name,
                      onDownload: () => onDownload(attachments[i]),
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

/// Approval history in the same icon-circle-and-line timeline as overtime.
class _ApprovalTimeline extends StatelessWidget {
  const _ApprovalTimeline({required this.approvals});

  final List<LeaveApproval> approvals;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Thin line from the first circle to the last one. The opaque status
        // badges hide it behind each icon.
        if (approvals.length > 1)
          Positioned(
            left: 9.5,
            top: 18,
            bottom: 18,
            child: Container(width: 1, color: AppPalette.fieldBorder),
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final approval in approvals)
              ApprovalStatusRow(
                icon: approval.status.icon,
                iconSize: 12,
                showNote: false,
                statusLabel: approval.status.approvalLabel,
                statusColor: approval.status.approvalColor,
                statusBackground: approval.status.approvalSurface,
                decidedAt: approval.decidedAt,
                approverName: approval.approverName,
                note: approval.note,
              ),
          ],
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
