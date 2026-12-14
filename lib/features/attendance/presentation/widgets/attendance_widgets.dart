import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/month_year_picker.dart';
import '../../domain/entities/attendance_record.dart';

/// Status options in the manual-attendance filter.
enum AttendanceStatusFilter { all, approved, rejected, pending }

extension AttendanceStatusFilterX on AttendanceStatusFilter {
  AttendanceStatus? get status => switch (this) {
    AttendanceStatusFilter.all => null,
    AttendanceStatusFilter.approved => AttendanceStatus.approved,
    AttendanceStatusFilter.rejected => AttendanceStatus.rejected,
    AttendanceStatusFilter.pending => AttendanceStatus.pending,
  };

  String get label => switch (this) {
    AttendanceStatusFilter.all => AppStrings.leaveStatusAll,
    AttendanceStatusFilter.approved => AppStrings.leaveStatusApproved,
    AttendanceStatusFilter.rejected => AppStrings.leaveStatusRejected,
    AttendanceStatusFilter.pending => AppStrings.leaveStatusPending,
  };
}

extension AttendanceStatusX on AttendanceStatus {
  String get label => switch (this) {
    AttendanceStatus.pending => AppStrings.attendanceStatusPending,
    AttendanceStatus.approved => AppStrings.attendanceStatusApproved,
    AttendanceStatus.rejected => AppStrings.attendanceStatusRejected,
  };

  Color get background => switch (this) {
    AttendanceStatus.pending => const Color(0xFFFFF4E4),
    AttendanceStatus.approved => AppPalette.successSurface,
    AttendanceStatus.rejected => AppPalette.dangerSurface,
  };

  Color get foreground => switch (this) {
    AttendanceStatus.pending => const Color(0xFFD98A1F),
    AttendanceStatus.approved => AppPalette.success,
    AttendanceStatus.rejected => AppPalette.danger,
  };
}

/// Status and month dropdowns above the manual-attendance list.
///
/// The two fields share the row equally, like the mock.
class AttendanceFilterBar extends StatelessWidget {
  const AttendanceFilterBar({
    required this.status,
    required this.month,
    required this.onStatusChanged,
    required this.onMonthChanged,
    super.key,
  });

  final AttendanceStatusFilter status;
  final DateTime month;
  final ValueChanged<AttendanceStatusFilter> onStatusChanged;
  final ValueChanged<DateTime> onMonthChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _FilterColumn(
            label: AppStrings.attendanceStatusFilter,
            child: _StatusMenu(value: status, onSelected: onStatusChanged),
          ),
        ),
        const SizedBox(width: 21),
        Expanded(
          child: _FilterColumn(
            label: AppStrings.attendanceMonthFilter,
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

  final AttendanceStatusFilter value;
  final ValueChanged<AttendanceStatusFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<AttendanceStatusFilter>(
      initialValue: value,
      onSelected: onSelected,
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      itemBuilder: (context) => [
        for (final filter in AttendanceStatusFilter.values)
          PopupMenuItem<AttendanceStatusFilter>(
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

class AttendanceStatusPill extends StatelessWidget {
  const AttendanceStatusPill({required this.status, this.label, super.key});

  final AttendanceStatus status;

  /// Optional server label; falls back to the shared short label.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final text = label?.trim() ?? '';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: status.background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text.isEmpty ? status.label : text,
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

/// One manual-attendance row with an inset accent bar, status pill and clocks.
///
/// Tapping the card opens the details sheet in the list page.
class AttendanceRecordCard extends StatelessWidget {
  const AttendanceRecordCard({required this.record, this.onTap, super.key});

  final AttendanceRecord record;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final showFooter = record.status != AttendanceStatus.approved;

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
                    padding: const EdgeInsets.fromLTRB(28, 12, 12, 12),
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
                                      AppStrings.formatDate(record.date),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                        height: 1.2,
                                        color: AppPalette.faint,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  AttendanceStatusPill(status: record.status),
                                ],
                              ),
                              const SizedBox(height: 10),
                              if (attendanceClockIsSet(record.jamMasuk))
                                _ClockLine(
                                  label: AppStrings.attendanceInPrefix,
                                  clock: record.jamMasuk,
                                ),
                              if (attendanceClockIsSet(record.jamMasuk) &&
                                  attendanceClockIsSet(record.jamKeluar))
                                const SizedBox(height: 6),
                              if (attendanceClockIsSet(record.jamKeluar))
                                _ClockLine(
                                  label: AppStrings.attendanceOutPrefix,
                                  clock: record.jamKeluar,
                                ),
                              if (showFooter) ...[
                                const SizedBox(height: 8),
                                const Divider(
                                  height: 1,
                                  thickness: 1,
                                  color: Color(0xFFF0F3F7),
                                ),
                                const SizedBox(height: 6),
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
                                        attendanceFooterText(record),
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
                        const SizedBox(width: 10),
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
    );
  }
}

/// Footer sentence for a manual-attendance row and its details sheet.
String attendanceFooterText(AttendanceRecord record) {
  switch (record.status) {
    case AttendanceStatus.pending:
      return AppStrings.attendanceWaitingFooter;
    case AttendanceStatus.approved:
      final decidedAt = record.lastApprovedStep?.actionAt;
      return decidedAt == null
          ? AppStrings.attendanceStatusApproved
          : AppStrings.attendanceApprovedFooter(decidedAt);
    case AttendanceStatus.rejected:
      return record.lastRejectedStep?.decisionNote ??
          AppStrings.attendanceRejectedFooter;
  }
}

class _ClockLine extends StatelessWidget {
  const _ClockLine({required this.label, required this.clock});

  final String label;
  final DateTime? clock;

  @override
  Widget build(BuildContext context) {
    final time = clock == null
        ? AppStrings.attendanceTimePlaceholder
        : AppStrings.formatClock(clock!);

    return Row(
      children: [
        Container(
          width: 18,
          height: 18,
          decoration: const BoxDecoration(
            color: AppPalette.ink,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.arrow_downward_rounded,
            size: 12,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: AppPalette.muted,
          ),
        ),
        const SizedBox(width: 8),
        const Text(
          ':',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: AppPalette.muted,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          time,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            height: 1.2,
            letterSpacing: 0.2,
            color: AppPalette.ink,
          ),
        ),
        const SizedBox(width: 4),
        const Text(
          AppStrings.attendanceWib,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: AppPalette.muted,
          ),
        ),
      ],
    );
  }
}

/// Small caption above a form field.
class AttendanceFormLabel extends StatelessWidget {
  const AttendanceFormLabel({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: AppPalette.ink,
      ),
    );
  }
}

/// Date box: `DD/MM/YYYY` with the calendar icon, matching the mock.
class AttendanceDateField extends StatelessWidget {
  const AttendanceDateField({
    required this.label,
    required this.placeholder,
    required this.onTap,
    this.value,
    this.hasError = false,
    super.key,
  });

  final String label;
  final String placeholder;
  final VoidCallback onTap;
  final String? value;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final isPlaceholder = value == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AttendanceFormLabel(label: label),
        const SizedBox(height: 10),
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              height: 50,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: hasError ? AppPalette.danger : AppPalette.fieldBorder,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      value ?? placeholder,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: isPlaceholder
                            ? FontWeight.w500
                            : FontWeight.w600,
                        color: isPlaceholder
                            ? AppPalette.muted
                            : AppPalette.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 18,
                    color: AppPalette.muted,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (hasError) const _FieldError(),
      ],
    );
  }
}

/// Centered `HH:mm WIB` time box.
class AttendanceTimeField extends StatelessWidget {
  const AttendanceTimeField({
    required this.label,
    required this.onTap,
    this.value,
    this.hasError = false,
    super.key,
  });

  final String label;
  final VoidCallback onTap;
  final String? value;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final isPlaceholder = value == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AttendanceFormLabel(label: label),
        const SizedBox(height: 10),
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              height: 50,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: hasError ? AppPalette.danger : AppPalette.fieldBorder,
                ),
              ),
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    value ?? AppStrings.attendanceTimePlaceholder,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.4,
                      color: isPlaceholder ? AppPalette.muted : AppPalette.ink,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    AppStrings.attendanceWib,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppPalette.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (hasError) const _FieldError(),
      ],
    );
  }
}

/// Tall text area with a live `0/500` counter inside the border.
class AttendanceReasonField extends StatelessWidget {
  const AttendanceReasonField({
    required this.label,
    required this.controller,
    required this.hint,
    this.hasError = false,
    this.onChanged,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final String hint;
  final bool hasError;
  final ValueChanged<String>? onChanged;

  static const int maxLength = 500;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AttendanceFormLabel(label: label),
        const SizedBox(height: 10),
        Container(
          height: 120,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: hasError ? AppPalette.danger : AppPalette.fieldBorder,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  expands: true,
                  maxLines: null,
                  minLines: null,
                  textAlignVertical: TextAlignVertical.top,
                  onChanged: onChanged,
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(maxLength),
                  ],
                  style: const TextStyle(
                    color: AppPalette.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    height: 1.45,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: hint,
                    hintStyle: const TextStyle(
                      color: AppPalette.muted,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      height: 1.45,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerRight,
                child: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: controller,
                  builder: (context, value, _) => Text(
                    '${value.text.length}/$maxLength',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppPalette.faint,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (hasError) const _FieldError(),
      ],
    );
  }
}

class _FieldError extends StatelessWidget {
  const _FieldError();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: 5),
      child: Text(
        AppStrings.notFilled,
        style: TextStyle(
          color: AppPalette.danger,
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

/// Fixed white action bar used at the bottom of both manual-attendance pages.
class AttendanceBottomBar extends StatelessWidget {
  const AttendanceBottomBar({
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    super.key,
  });

  final String label;
  final VoidCallback onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 50,
          child: FilledButton(
            onPressed: isLoading ? null : onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: AppPalette.accent,
              foregroundColor: Colors.white,
              disabledBackgroundColor: const Color(0x992F63FF),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: isLoading
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(label),
          ),
        ),
      ),
    );
  }
}

/// Optional photo upload for a manual-attendance request.
///
/// Mirrors the supporting-document field used by the leave/overtime forms:
/// every selected photo is listed with a remove button while the drop zone
/// stays available so the user can add more than one.
class AttendanceAttachmentField extends StatelessWidget {
  const AttendanceAttachmentField({
    required this.attachments,
    required this.onPick,
    required this.onRemove,
    this.hasError = false,
    super.key,
  });

  final List<AttendanceAttachment> attachments;
  final VoidCallback onPick;
  final ValueChanged<AttendanceAttachment> onRemove;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final borderColor = hasError ? AppPalette.danger : AppPalette.fieldBorder;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Flexible(
              child: Text(
                AppStrings.attendanceAttachmentSection,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppPalette.ink,
                ),
              ),
            ),
            SizedBox(width: 6),
            Text(
              AppStrings.leaveOptional,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppPalette.muted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        for (final attachment in attachments) ...[
          _SelectedAttendanceAttachment(
            attachment: attachment,
            onRemove: () => onRemove(attachment),
          ),
          const SizedBox(height: 9),
        ],
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: onPick,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: borderColor),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.cloud_download_rounded,
                    size: 38,
                    color: AppPalette.faint,
                  ),
                  SizedBox(height: 8),
                  Text(
                    AppStrings.leaveAttachmentPick,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppPalette.muted,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    AppStrings.attendanceAttachmentTypes,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      color: AppPalette.faint,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SelectedAttendanceAttachment extends StatelessWidget {
  const _SelectedAttendanceAttachment({
    required this.attachment,
    required this.onRemove,
  });

  final AttendanceAttachment attachment;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppPalette.fieldBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppPalette.infoSurface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.image_outlined,
              size: 22,
              color: AppPalette.accent,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              attachment.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: 1.35,
                color: AppPalette.ink,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 40,
            height: 40,
            child: Material(
              color: AppPalette.field,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: onRemove,
                customBorder: const CircleBorder(),
                child: const Center(
                  child: Icon(
                    Icons.close_rounded,
                    size: 20,
                    color: AppPalette.muted,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
