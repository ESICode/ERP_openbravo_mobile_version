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
import '../../../profile/presentation/widgets/profile_save_section.dart';
import '../../domain/entities/overtime_request.dart';
import '../../overtime_providers.dart';
import '../widgets/overtime_form_fields.dart';

/// Form for a new overtime request.
///
/// Submitting uploads the picked attachments, then posts the request to
/// `POST /api/overtime`. The form collects the after-schedule and
/// before-schedule overtime with their own rest breaks. It validates the date,
/// at least one overtime duration, the title and reason, plus the 5 MB limit
/// per attachment.
class OvertimeCreatePage extends ConsumerStatefulWidget {
  const OvertimeCreatePage({super.key});

  @override
  ConsumerState<OvertimeCreatePage> createState() => _OvertimeCreatePageState();
}

class _OvertimeCreatePageState extends ConsumerState<OvertimeCreatePage> {
  static const int _maxAttachmentBytes = 5 * 1024 * 1024;
  static const Set<String> _allowedExtensions = {'pdf', 'png', 'jpg', 'jpeg'};

  final TextEditingController _title = TextEditingController();
  final TextEditingController _reason = TextEditingController();

  DateTime? _date;
  Duration _afterWork = Duration.zero;
  Duration _afterBreak = Duration.zero;
  Duration _beforeWork = Duration.zero;
  Duration _beforeBreak = Duration.zero;
  final List<OvertimeAttachment> _attachments = [];
  Set<String> _errors = {};
  bool _pickingAttachment = false;
  bool _submitting = false;

  @override
  void dispose() {
    _title.dispose();
    _reason.dispose();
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
      initialDate: _date ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
      helpText: AppStrings.overtimeRequestDateLabel,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _date = DateUtils.dateOnly(picked);
      _errors = {..._errors}..remove('date');
    });
  }

  Future<void> _pickDuration({
    required bool beforeWork,
    required bool isBreak,
  }) async {
    final title = isBreak
        ? AppStrings.overtimeBreakLabel
        : (beforeWork
              ? AppStrings.overtimeBeforeWorkLabel
              : AppStrings.overtimeAfterWorkLabel);
    final current = beforeWork
        ? (isBreak ? _beforeBreak : _beforeWork)
        : (isBreak ? _afterBreak : _afterWork);
    final picked = await showOvertimeDurationPicker(
      context: context,
      title: title,
      initial: current,
    );
    if (picked == null || !mounted) return;

    setState(() {
      if (beforeWork) {
        if (isBreak) {
          _beforeBreak = picked;
        } else {
          _beforeWork = picked;
        }
      } else {
        if (isBreak) {
          _afterBreak = picked;
        } else {
          _afterWork = picked;
        }
      }
      _errors = {..._errors}..remove('duration');
    });
  }

  Future<void> _pickAttachments() async {
    if (_pickingAttachment) return;
    setState(() => _pickingAttachment = true);

    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: _allowedExtensions.toList(growable: false),
        dialogTitle: AppStrings.overtimeAttachmentSection,
      );
      if (files.isEmpty || !mounted) return;

      final added = <OvertimeAttachment>[];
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
        // Keep a copy on the device so the attachment outlives this widget (and
        // can be re-read without holding 5 MB in memory). A failed copy is
        // logged by the store; the in-memory bytes still work for this session.
        final path = await AttachmentStore.instance.save(
          bytes: bytes,
          name: file.name,
        );
        added.add(
          OvertimeAttachment(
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
              ? AppStrings.leaveAttachmentTooLarge
              : AppStrings.leaveAttachmentSomeSkipped,
        );
      }
    } on Object {
      if (mounted) _showMessage(AppStrings.leaveAttachmentPickFailed);
    } finally {
      if (mounted) setState(() => _pickingAttachment = false);
    }
  }

  void _removeAttachment(OvertimeAttachment attachment) {
    final path = attachment.path;
    if (path != null) {
      unawaited(AttachmentStore.instance.delete(path));
    }
    setState(() => _attachments.remove(attachment));
  }

  Future<void> _submit() async {
    if (_submitting) return;
    FocusScope.of(context).unfocus();

    final title = _title.text.trim();
    final reason = _reason.text.trim();
    final hasWork = _afterWork > Duration.zero || _beforeWork > Duration.zero;
    final errors = <String>{
      if (_date == null) 'date',
      if (!hasWork) 'duration',
      if (title.isEmpty) 'title',
      if (reason.isEmpty) 'reason',
    };
    setState(() => _errors = errors);

    if (errors.isNotEmpty) {
      _showMessage(AppStrings.leaveRequiredField);
      return;
    }
    if (_afterBreak > _afterWork || _beforeBreak > _beforeWork) {
      _showMessage(AppStrings.overtimeInvalidBreak);
      return;
    }

    final date = _date!;
    final repository = ref.read(overtimeRepositoryProvider);
    setState(() => _submitting = true);

    try {
      final attachmentNames = _attachments.isEmpty
          ? const <String>[]
          : await repository.uploadAttachments(_attachments);
      final result = await repository.create(
        date: date,
        title: title,
        // The boxes collect the paid work time; each API schedule field gets
        // the work time plus the break for that side.
        afterDurationMinutes: _afterWork.inMinutes,
        afterBreakMinutes: _afterBreak.inMinutes,
        beforeDurationMinutes: _beforeWork.inMinutes,
        beforeBreakMinutes: _beforeBreak.inMinutes,
        reason: reason,
        attachmentNames: attachmentNames,
      );
      if (!mounted) return;
      ref.invalidate(overtimeRequestsProvider);

      // Back to the list with the month and the middleware's own message.
      final request = result.request;
      final month = DateTime(request.date.year, request.date.month);
      final value = (month: month, message: result.message);
      if (context.canPop()) {
        context.pop(value);
      } else {
        context.go(Routes.overtime);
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

  static String _mimeTypeFor(String extension) {
    return switch (extension) {
      'pdf' => 'application/pdf',
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      _ => 'application/octet-stream',
    };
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
              title: AppStrings.overtimeCreateTitle,
              subtitle: AppStrings.overtimeCreateSubtitle,
              topInset: topInset,
              subtitleIndent: false,
              onBack: () => _back(context),
            ),
            Expanded(
              child: SafeArea(
                top: false,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
                  children: [
                    _FormCard(
                      children: [
                        const Text(
                          AppStrings.overtimeFormTitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                            color: AppPalette.ink,
                          ),
                        ),
                        const SizedBox(height: 21),
                        OvertimeDateField(
                          label: AppStrings.overtimeRequestDateLabel,
                          placeholder: AppStrings.leaveDatePlaceholder,
                          value: _date == null
                              ? null
                              : AppStrings.formatDate(_date!),
                          hasError: _errors.contains('date'),
                          onTap: _pickDate,
                        ),
                        const SizedBox(height: 18),
                        _OvertimeDurationRow(
                          overtimeLabel: AppStrings.overtimeAfterWorkLabel,
                          overtime: _afterWork,
                          breakDuration: _afterBreak,
                          hasError: _errors.contains('duration'),
                          onPickOvertime: () =>
                              _pickDuration(beforeWork: false, isBreak: false),
                          onPickBreak: () =>
                              _pickDuration(beforeWork: false, isBreak: true),
                        ),
                        const SizedBox(height: 18),
                        _OvertimeDurationRow(
                          overtimeLabel: AppStrings.overtimeBeforeWorkLabel,
                          overtime: _beforeWork,
                          breakDuration: _beforeBreak,
                          hasError: _errors.contains('duration'),
                          onPickOvertime: () =>
                              _pickDuration(beforeWork: true, isBreak: false),
                          onPickBreak: () =>
                              _pickDuration(beforeWork: true, isBreak: true),
                        ),
                        const SizedBox(height: 18),
                        OvertimeTextField(
                          label: AppStrings.overtimeTitleLabel,
                          controller: _title,
                          hint: AppStrings.overtimeTitleHint,
                          hasError: _errors.contains('title'),
                          onChanged: (_) => _clear('title'),
                        ),
                        const SizedBox(height: 18),
                        OvertimeReasonField(
                          label: AppStrings.overtimeReasonLabel,
                          controller: _reason,
                          hint: AppStrings.overtimeReasonHint,
                          hasError: _errors.contains('reason'),
                          onChanged: (_) => _clear('reason'),
                        ),
                        const SizedBox(height: 18),
                        OvertimeAttachmentField(
                          attachments: _attachments,
                          hasError: _errors.contains('attachment'),
                          onPick: _pickingAttachment ? () {} : _pickAttachments,
                          onRemove: _removeAttachment,
                        ),
                      ],
                    ),
                    const SizedBox(height: 21),
                    ProfileSaveSection(
                      label: AppStrings.overtimeSubmit,
                      note: null,
                      isLoading: _submitting,
                      onPressed: _submit,
                    ),
                  ],
                ),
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
}

/// One `Lembur …` / `Istirahat` pair of duration boxes.
class _OvertimeDurationRow extends StatelessWidget {
  const _OvertimeDurationRow({
    required this.overtimeLabel,
    required this.overtime,
    required this.breakDuration,
    required this.hasError,
    required this.onPickOvertime,
    required this.onPickBreak,
  });

  final String overtimeLabel;
  final Duration overtime;
  final Duration breakDuration;
  final bool hasError;
  final VoidCallback onPickOvertime;
  final VoidCallback onPickBreak;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _OvertimeDurationField(
            label: overtimeLabel,
            value: overtime,
            hasError: hasError,
            onTap: onPickOvertime,
          ),
        ),
        const SizedBox(width: 21),
        Expanded(
          child: _OvertimeDurationField(
            label: AppStrings.overtimeBreakLabel,
            value: breakDuration,
            hasError: hasError,
            onTap: onPickBreak,
          ),
        ),
      ],
    );
  }
}

/// Label plus the `HH:MM Jam` box that opens the duration wheels.
class _OvertimeDurationField extends StatelessWidget {
  const _OvertimeDurationField({
    required this.label,
    required this.value,
    required this.hasError,
    required this.onTap,
  });

  final String label;
  final Duration value;
  final bool hasError;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OvertimeFormLabel(label: label),
        const SizedBox(height: 10),
        OvertimeDurationBox(
          value: _format(value),
          unit: AppStrings.overtimeHoursUnit,
          hasError: hasError,
          onTap: onTap,
        ),
      ],
    );
  }

  static String _format(Duration value) {
    final hours = value.inHours.toString().padLeft(2, '0');
    final minutes = (value.inMinutes % 60).toString().padLeft(2, '0');
    return '$hours:$minutes';
  }
}

/// Flat white card with a thin border, matching the create-form mock.
class _FormCard extends StatelessWidget {
  const _FormCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(21, 15, 21, 33),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}
