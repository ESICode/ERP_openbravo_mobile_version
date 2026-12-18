import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/services/attachment_store.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../../../core/widgets/wheel_time_picker.dart';
import '../../attendance_providers.dart';
import '../../domain/entities/attendance_record.dart';
import '../widgets/attendance_widgets.dart';

/// Manual-attendance form (`POST /api/attendance/manual`).
///
/// Only the fields in the mock are collected. The API requires a single
/// `reason`; the clock-in reason fills it and is also sent as `catatanMasuk`,
/// while the clock-out reason goes to `catatanKeluar`.
class AttendanceCreatePage extends ConsumerStatefulWidget {
  const AttendanceCreatePage({super.key});

  @override
  ConsumerState<AttendanceCreatePage> createState() =>
      _AttendanceCreatePageState();
}

class _AttendanceCreatePageState extends ConsumerState<AttendanceCreatePage> {
  static const Set<String> _allowedExtensions = {'png', 'jpg', 'jpeg'};
  static const int _maxAttachmentBytes = 5 * 1024 * 1024;

  final TextEditingController _reasonIn = TextEditingController();
  final TextEditingController _reasonOut = TextEditingController();

  DateTime? _date;
  TimeOfDay? _jamMasuk;
  TimeOfDay? _jamKeluar;
  final List<AttendanceAttachment> _attachments = [];
  Set<String> _errors = {};
  bool _pickingAttachment = false;
  bool _submitting = false;

  @override
  void dispose() {
    _reasonIn.dispose();
    _reasonOut.dispose();
    super.dispose();
  }

  void _clear(String field) {
    if (!_errors.contains(field)) return;
    setState(() => _errors = {..._errors}..remove(field));
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? DateUtils.dateOnly(now),
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
      helpText: AppStrings.attendanceFormDateLabel,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _date = DateUtils.dateOnly(picked);
      _errors = {..._errors}..remove('date');
    });
  }

  Future<void> _pickTime({required bool isOut}) async {
    final initial = isOut
        ? (_jamKeluar ?? const TimeOfDay(hour: 17, minute: 0))
        : (_jamMasuk ?? const TimeOfDay(hour: 8, minute: 0));
    final picked = await showWheelTimePicker(
      context: context,
      title: isOut
          ? AppStrings.attendanceFormOutTimeLabel
          : AppStrings.attendanceFormInTimeLabel,
      initial: initial,
      indicatorKeyPrefix: 'attendanceWheelIndicator',
    );
    if (picked == null || !mounted) return;
    // The form treats 00:00 as "not filled", so store it as null instead of a
    // clock that would make the matching reason look required.
    final effective = picked.hour == 0 && picked.minute == 0 ? null : picked;
    setState(() {
      if (isOut) {
        _jamKeluar = effective;
        _errors = {..._errors}..remove('out');
      } else {
        _jamMasuk = effective;
        _errors = {..._errors}..remove('in');
      }
    });
  }

  Future<void> _pickAttachments() async {
    if (_pickingAttachment) return;
    setState(() => _pickingAttachment = true);

    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: _allowedExtensions.toList(growable: false),
        dialogTitle: AppStrings.attendanceAttachmentSection,
      );
      if (files.isEmpty || !mounted) return;

      final added = <AttendanceAttachment>[];
      var rejected = false;
      for (final file in files) {
        final extension = (file.extension ?? '').toLowerCase();
        if (!_allowedExtensions.contains(extension)) {
          rejected = true;
          continue;
        }

        final length = await file.length();
        if (length == null || length > _maxAttachmentBytes) {
          rejected = true;
          continue;
        }

        final bytes = await file.readAsBytes();
        final path = await AttachmentStore.instance.save(
          bytes: bytes,
          name: file.name,
        );
        added.add(
          AttendanceAttachment(
            name: file.name,
            mimeType: _mimeTypeFor(extension),
            sizeBytes: length,
            bytes: bytes,
            path: path,
          ),
        );
      }

      if (!mounted) return;
      if (added.isNotEmpty) {
        setState(() => _attachments.addAll(added));
      }
      if (rejected) {
        _showMessage(
          added.isEmpty
              ? AppStrings.attendanceAttachmentTooLarge
              : AppStrings.attendanceAttachmentSkipped,
        );
      }
    } on Object {
      if (mounted) _showMessage(AppStrings.attendanceAttachmentPickFailed);
    } finally {
      if (mounted) setState(() => _pickingAttachment = false);
    }
  }

  void _removeAttachment(AttendanceAttachment attachment) {
    final path = attachment.path;
    if (path != null) {
      unawaited(AttachmentStore.instance.delete(path));
    }
    setState(() => _attachments.remove(attachment));
  }

  static bool _timeIsSet(TimeOfDay? time) =>
      time != null && (time.hour != 0 || time.minute != 0);

  static String _mimeTypeFor(String extension) {
    return switch (extension) {
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      _ => 'application/octet-stream',
    };
  }

  Future<void> _submit() async {
    if (_submitting) return;
    FocusScope.of(context).unfocus();

    final date = _date;
    final masuk = _timeIsSet(_jamMasuk) ? _jamMasuk : null;
    final keluar = _timeIsSet(_jamKeluar) ? _jamKeluar : null;
    final reasonIn = _reasonIn.text.trim();
    final reasonOut = _reasonOut.text.trim();
    final clocksMissing = masuk == null && keluar == null;
    final errors = <String>{
      if (date == null) 'date',
      // A reason is only required for the clock that was actually filled.
      if (masuk != null && reasonIn.isEmpty) 'inReason',
      if (keluar != null && reasonOut.isEmpty) 'outReason',
    };
    setState(() => _errors = errors);

    if (clocksMissing) {
      _showMessage(AppStrings.attendanceClockRequired);
      return;
    }

    if (errors.isNotEmpty) {
      _showMessage(AppStrings.notFilled);
      return;
    }

    if (masuk != null && keluar != null) {
      final masukMinutes = masuk.hour * 60 + masuk.minute;
      final keluarMinutes = keluar.hour * 60 + keluar.minute;
      if (keluarMinutes <= masukMinutes) {
        setState(() => _errors = {..._errors}..add('out'));
        _showMessage(AppStrings.attendanceTimeOrderInvalid);
        return;
      }
    }

    final jamMasuk = masuk == null
        ? null
        : DateTime(date!.year, date.month, date.day, masuk.hour, masuk.minute);
    final jamKeluar = keluar == null
        ? null
        : DateTime(
            date!.year,
            date.month,
            date.day,
            keluar.hour,
            keluar.minute,
          );

    setState(() => _submitting = true);
    try {
      final repository = ref.read(attendanceRepositoryProvider);
      final attachmentNames = _attachments.isEmpty
          ? const <String>[]
          : await repository.uploadAttachments(_attachments);

      final result = await repository.create(
        jamMasuk: jamMasuk,
        jamKeluar: jamKeluar,
        reason: masuk != null ? reasonIn : reasonOut,
        catatanMasuk: masuk != null ? reasonIn : '',
        catatanKeluar: keluar != null ? reasonOut : '',
        attachmentNames: attachmentNames,
      );
      if (!mounted) return;

      final message = result.message.trim().isEmpty
          ? AppStrings.attendanceSubmitSuccess
          : result.message.trim();
      final monthSource = jamMasuk ?? jamKeluar!;
      final value = (
        record: result.record,
        month: DateTime(monthSource.year, monthSource.month),
        message: message,
      );
      if (context.canPop()) {
        context.pop(value);
      } else {
        context.go(Routes.attendance);
      }
    } on Failure catch (error) {
      if (mounted) _showMessage(error.message);
    } on Object {
      if (mounted) _showMessage(AppStrings.unknown);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  static String? _timeLabel(TimeOfDay? time) {
    if (time == null) return null;
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;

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
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppPalette.cardBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            AppStrings.attendancePageTitle,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppPalette.ink,
                            ),
                          ),
                          const SizedBox(height: 20),
                          AttendanceDateField(
                            label: AppStrings.attendanceFormDateLabel,
                            placeholder: AppStrings.leaveDatePlaceholder,
                            value: _date == null
                                ? null
                                : AppStrings.formatDate(_date!),
                            hasError: _errors.contains('date'),
                            onTap: _pickDate,
                          ),
                          const SizedBox(height: 18),
                          AttendanceTimeField(
                            label: AppStrings.attendanceFormInTimeLabel,
                            value: _timeLabel(_jamMasuk),
                            hasError: _errors.contains('in'),
                            onTap: () => _pickTime(isOut: false),
                          ),
                          const SizedBox(height: 18),
                          AttendanceReasonField(
                            label: AppStrings.attendanceFormInReasonLabel,
                            controller: _reasonIn,
                            hint: AppStrings.attendanceInReasonHint,
                            hasError: _errors.contains('inReason'),
                            onChanged: (_) => _clear('inReason'),
                          ),
                          const SizedBox(height: 18),
                          AttendanceTimeField(
                            label: AppStrings.attendanceFormOutTimeLabel,
                            value: _timeLabel(_jamKeluar),
                            hasError: _errors.contains('out'),
                            onTap: () => _pickTime(isOut: true),
                          ),
                          const SizedBox(height: 18),
                          AttendanceReasonField(
                            label: AppStrings.attendanceFormOutReasonLabel,
                            controller: _reasonOut,
                            hint: AppStrings.attendanceOutReasonHint,
                            hasError: _errors.contains('outReason'),
                            onChanged: (_) => _clear('outReason'),
                          ),
                          const SizedBox(height: 18),
                          AttendanceAttachmentField(
                            attachments: _attachments,
                            hasError: _errors.contains('attachment'),
                            onPick: _pickingAttachment
                                ? () {}
                                : _pickAttachments,
                            onRemove: _removeAttachment,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: AttendanceBottomBar(
          label: AppStrings.attendanceSubmit,
          isLoading: _submitting,
          onPressed: _submit,
        ),
      ),
    );
  }

  static void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.attendance);
    }
  }
}
