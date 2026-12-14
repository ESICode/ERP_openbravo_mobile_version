import 'package:flutter/material.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/approval_status_row.dart';
import '../../../../core/widgets/month_year_picker.dart';
import '../../domain/entities/overtime_request.dart';

/// Status options in the overtime filter.
enum OvertimeStatusFilter { all, approved, rejected, pending }

extension OvertimeStatusFilterX on OvertimeStatusFilter {
  OvertimeStatus? get status => switch (this) {
    OvertimeStatusFilter.all => null,
    OvertimeStatusFilter.approved => OvertimeStatus.approved,
    OvertimeStatusFilter.rejected => OvertimeStatus.rejected,
    OvertimeStatusFilter.pending => OvertimeStatus.pending,
  };

  String get label => switch (this) {
    OvertimeStatusFilter.all => AppStrings.leaveStatusAll,
    OvertimeStatusFilter.approved => AppStrings.leaveStatusApproved,
    OvertimeStatusFilter.rejected => AppStrings.leaveStatusRejected,
    OvertimeStatusFilter.pending => AppStrings.leaveStatusPending,
  };
}

extension OvertimeStatusX on OvertimeStatus {
  String get label => switch (this) {
    OvertimeStatus.approved => AppStrings.leaveStatusApproved,
    OvertimeStatus.rejected => AppStrings.leaveStatusRejected,
    OvertimeStatus.pending => AppStrings.leaveStatusPending,
    OvertimeStatus.cancelled => AppStrings.leaveStatusCancelled,
  };

  Color get background => switch (this) {
    OvertimeStatus.approved => const Color(0xFFEAF8F4),
    OvertimeStatus.rejected => AppPalette.dangerSurface,
    OvertimeStatus.pending => const Color(0xFFFFF4E5),
    OvertimeStatus.cancelled => const Color(0xFFF1F5F9),
  };

  Color get foreground => switch (this) {
    OvertimeStatus.approved => const Color(0xFF209B8E),
    OvertimeStatus.rejected => AppPalette.danger,
    OvertimeStatus.pending => const Color(0xFFC97A00),
    OvertimeStatus.cancelled => AppPalette.muted,
  };

  IconData get icon => switch (this) {
    OvertimeStatus.approved => Icons.check_rounded,
    OvertimeStatus.rejected => Icons.close_rounded,
    OvertimeStatus.pending => Icons.access_time_filled_rounded,
    OvertimeStatus.cancelled => Icons.close_rounded,
  };

  /// Colour of the circular status badge on an approval row.
  Color get approvalColor => switch (this) {
    OvertimeStatus.approved => const Color(0xFF1FA79B),
    OvertimeStatus.rejected => AppPalette.danger,
    OvertimeStatus.pending => const Color(0xFFD98A1F),
    OvertimeStatus.cancelled => AppPalette.danger,
  };

  Color get approvalSurface => switch (this) {
    OvertimeStatus.approved => const Color(0xFFE3F6F3),
    OvertimeStatus.rejected => AppPalette.dangerSurface,
    OvertimeStatus.pending => const Color(0xFFFFF4E4),
    OvertimeStatus.cancelled => AppPalette.dangerSurface,
  };

  String get approvalLabel => switch (this) {
    OvertimeStatus.approved => AppStrings.leaveStatusApproved,
    OvertimeStatus.rejected => AppStrings.leaveStatusRejected,
    OvertimeStatus.pending => AppStrings.leaveApprovalPending,
    OvertimeStatus.cancelled => AppStrings.leaveStatusCancelled,
  };
}

/// Status and month dropdowns above the overtime list.
///
/// The two fields share the row equally, like the mock.
class OvertimeFilterBar extends StatelessWidget {
  const OvertimeFilterBar({
    required this.status,
    required this.month,
    required this.onStatusChanged,
    required this.onMonthChanged,
    super.key,
  });

  final OvertimeStatusFilter status;
  final DateTime month;
  final ValueChanged<OvertimeStatusFilter> onStatusChanged;
  final ValueChanged<DateTime> onMonthChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _FilterColumn(
            label: AppStrings.overtimeStatusFilter,
            child: _StatusMenu(value: status, onSelected: onStatusChanged),
          ),
        ),
        const SizedBox(width: 21),
        Expanded(
          child: _FilterColumn(
            label: AppStrings.overtimeMonthFilter,
            child: _MonthBox(month: month, onChanged: onMonthChanged),
          ),
        ),
      ],
    );
  }
}

class _FilterColumn extends StatelessWidget {
  const _FilterColumn({required this.label, required this.child});

  final String label;
  final Widget child;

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
        const SizedBox(height: 7),
        child,
      ],
    );
  }
}

class _StatusMenu extends StatelessWidget {
  const _StatusMenu({required this.value, required this.onSelected});

  final OvertimeStatusFilter value;
  final ValueChanged<OvertimeStatusFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<OvertimeStatusFilter>(
      initialValue: value,
      onSelected: onSelected,
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      itemBuilder: (context) => [
        for (final filter in OvertimeStatusFilter.values)
          PopupMenuItem<OvertimeStatusFilter>(
            value: filter,
            child: Text(filter.label),
          ),
      ],
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppPalette.fieldBorder),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                value.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppPalette.ink,
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: AppPalette.muted,
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthBox extends StatelessWidget {
  const _MonthBox({required this.month, required this.onChanged});

  final DateTime month;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: () async {
          final picked = await showMonthYearPicker(
            context: context,
            initial: month,
          );
          if (picked != null) onChanged(picked);
        },
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppPalette.fieldBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  AppStrings.formatMonthYearLong(month),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppPalette.ink,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: AppPalette.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One overtime row with an inset accent bar, status pill and reason.
///
/// A pending request also shows who it is waiting for, below a divider.
class OvertimeCard extends StatelessWidget {
  const OvertimeCard({required this.request, required this.onTap, super.key});

  final OvertimeRequest request;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // `/my` does not include the approval chain, so a pending request may not
    // know its current approver yet; the note still shows without a name.
    final pendingName = request.pendingApproval?.approverName;
    final showPending = request.status == OvertimeStatus.pending;
    // Lists show the document's `title` (judul) rather than the free-text
    // reason. Older rows without a title fall back to the reason.
    final title = request.title.trim().isNotEmpty
        ? request.title.trim()
        : (request.reason.trim().isNotEmpty
              ? request.reason.trim()
              : AppStrings.overtimeFallbackTitle);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.cardBorder),
        boxShadow: AppPalette.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 97),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 3,
                    margin: const EdgeInsets.symmetric(vertical: 9),
                    decoration: BoxDecoration(
                      color: AppPalette.accent,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(31, 9, 14, 9),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        AppStrings.formatDate(request.date),
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                          height: 1.2,
                                          color: AppPalette.faint,
                                        ),
                                      ),
                                    ),
                                    OvertimeStatusPill(status: request.status),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  request.durationLabel,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    height: 1.2,
                                    color: AppPalette.ink,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                    height: 1.2,
                                    color: AppPalette.muted,
                                  ),
                                ),
                                if (showPending) ...[
                                  const SizedBox(height: 3),
                                  const Divider(
                                    height: 1,
                                    thickness: 1,
                                    color: Color(0xFFF0F3F7),
                                  ),
                                  const SizedBox(height: 3),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.error_rounded,
                                        size: 15,
                                        color: Color(0xFFF5D175),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          pendingName == null
                                              ? AppStrings.leaveApprovalPending
                                              : AppStrings.overtimePendingNote(
                                                  pendingName,
                                                ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500,
                                            height: 1.2,
                                            color: AppPalette.muted,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 11),
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: AppPalette.muted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class OvertimeStatusPill extends StatelessWidget {
  const OvertimeStatusPill({required this.status, super.key});

  final OvertimeStatus status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: status.background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          height: 1.3,
          color: status.foreground,
        ),
      ),
    );
  }
}

class OvertimeInfoEntry {
  const OvertimeInfoEntry({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;
}

/// The "Informasi pengajuan" block: one row per field with an icon, a dark
/// label, an aligned colon and a dark value.
class OvertimeInfoTable extends StatelessWidget {
  const OvertimeInfoTable({required this.entries, super.key});

  final List<OvertimeInfoEntry> entries;

  @override
  Widget build(BuildContext context) {
    return Table(
      columnWidths: const {
        0: IntrinsicColumnWidth(),
        1: IntrinsicColumnWidth(),
        2: IntrinsicColumnWidth(),
        3: FlexColumnWidth(),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        for (final entry in entries)
          TableRow(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8, top: 5, bottom: 5),
                child: Icon(entry.icon, size: 16, color: AppPalette.muted),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 6, top: 5.5, bottom: 5.5),
                child: Text(
                  entry.label,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: AppPalette.ink,
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(right: 16, top: 5.5, bottom: 5.5),
                child: Text(
                  ':',
                  style: TextStyle(fontSize: 12.5, color: AppPalette.ink),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5.5),
                child: Text(
                  entry.value,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    height: 1.25,
                    color: AppPalette.ink,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// One row per approver, in the icon → name → time order:
///
/// ```
/// (check)  Sambal Mitra   10:00 - 28 Oktober 2026
/// ```
class OvertimeApprovalList extends StatelessWidget {
  const OvertimeApprovalList({required this.approvals, super.key});

  final List<OvertimeApproval> approvals;

  @override
  Widget build(BuildContext context) {
    final rows = approvals.isEmpty
        ? const [
            OvertimeApproval(
              approverName: AppStrings.leaveApproverFallback,
              status: OvertimeStatus.pending,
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
            child: Container(width: 1, color: AppPalette.fieldBorder),
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final row in rows)
              ApprovalStatusRow(
                icon: row.status.icon,
                // The glyph is larger than the leave rows but still fits the
                // unchanged 20 px circle.
                iconSize: 12,
                showNote: false,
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

/// Red PDF tile plus the attachment name and a download action.
class OvertimeAttachmentRow extends StatelessWidget {
  const OvertimeAttachmentRow({
    required this.attachment,
    this.isDownloading = false,
    this.onDownload,
    super.key,
  });

  final OvertimeAttachment attachment;
  final bool isDownloading;
  final VoidCallback? onDownload;

  @override
  Widget build(BuildContext context) {
    final isPdf = attachment.isPdf;

    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: isPdf ? AppPalette.dangerSurface : AppPalette.infoSurface,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            isPdf ? Icons.picture_as_pdf_rounded : Icons.image_outlined,
            size: 18,
            color: isPdf ? AppPalette.danger : AppPalette.accent,
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 200),
              child: Text(
                attachment.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  height: 1.35,
                  color: AppPalette.muted,
                ),
              ),
            ),
          ),
        ),
        if (onDownload != null) ...[
          const SizedBox(width: 8),
          SizedBox(
            width: 40,
            height: 40,
            child: Material(
              color: AppPalette.infoSurface,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: isDownloading ? null : onDownload,
                customBorder: const CircleBorder(),
                child: Center(
                  child: isDownloading
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(
                          Icons.download_rounded,
                          size: 20,
                          color: AppPalette.accent,
                        ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Full-width download button below the detail card, without an icon.
class OvertimeDownloadButton extends StatelessWidget {
  const OvertimeDownloadButton({
    required this.isDownloading,
    required this.onPressed,
    super.key,
  });

  final bool isDownloading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: FilledButton(
        onPressed: isDownloading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppPalette.accent,
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0x992F63FF),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: Theme.of(context).textTheme.labelLarge
              ?.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        child: isDownloading
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Text(AppStrings.overtimeDownload),
      ),
    );
  }
}
