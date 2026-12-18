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
import '../../../profile/presentation/widgets/profile_form_card.dart';
import '../../../profile/presentation/widgets/profile_save_section.dart';
import '../../data/leave_fixtures.dart';
import '../../domain/entities/leave_delegate.dart';
import '../../domain/entities/leave_request.dart';
import '../../leave_providers.dart';
import '../widgets/leave_attachment_field.dart';
import '../widgets/leave_form_fields.dart';

/// Form for a new leave or permission request.
///
/// Submitting uploads the picked attachments, then posts the request to
/// `POST /api/leave`. The leave type is sent as `title`, while the delegate
/// comes from `/api/leave/delegates`. Required fields are the only client-side
/// validation; the server owns the rest and its message is shown as-is.
class LeaveCreatePage extends ConsumerStatefulWidget {
  const LeaveCreatePage({super.key});

  @override
  ConsumerState<LeaveCreatePage> createState() => _LeaveCreatePageState();
}

class _LeaveCreatePageState extends ConsumerState<LeaveCreatePage> {
  static const Set<String> _allowedExtensions = {
    'pdf',
    'png',
    'jpg',
    'jpeg',
    'webp',
    'doc',
    'docx',
  };

  final TextEditingController _reason = TextEditingController();

  /// Leave type selected in the form; posted as the request `title`.
  String? _leaveType;
  DateTime? _startDate;
  DateTime? _endDate;
  LeaveDelegate? _delegate;
  List<LeaveAttachment> _attachments = const [];
  Set<String> _errors = {};
  bool _pickingAttachment = false;
  bool _submitting = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _clear(String field) {
    if (!_errors.contains(field)) return;
    setState(() => _errors = {..._errors}..remove(field));
  }

  Future<void> _pickDate({required bool isStart}) async {
    final now = DateTime.now();
    final initial = isStart
        ? (_startDate ?? now)
        : (_endDate ?? _startDate ?? now);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
      helpText: isStart
          ? AppStrings.leaveStartDateLabel
          : AppStrings.leaveEndDateLabel,
    );
    if (picked == null || !mounted) return;

    setState(() {
      final date = DateUtils.dateOnly(picked);
      if (isStart) {
        _startDate = date;
        if (_endDate != null && _endDate!.isBefore(date)) {
          _endDate = null;
        }
        _errors = {..._errors}..remove('start');
      } else {
        _endDate = date;
        _errors = {..._errors}..remove('end');
      }
    });
  }

  Future<void> _pickLeaveType() async {
    final value = await showProfileOptions(
      context: context,
      title: AppStrings.leaveTypeLabel,
      options: LeaveFixtures.leaveTypes,
      selected: _leaveType ?? '',
    );
    if (value == null || !mounted) return;
    setState(() {
      _leaveType = value;
      _errors = {..._errors}..remove('type');
    });
  }

  Future<void> _pickDelegation() async {
    List<LeaveDelegate> delegates;
    try {
      final current = ref.read(leaveDelegatesProvider);
      delegates =
          current.value ?? await ref.read(leaveDelegatesProvider.future);
    } on Object {
      if (!mounted) return;
      // Let the next tap retry instead of keeping the failed state forever.
      ref.invalidate(leaveDelegatesProvider);
      _showMessage(AppStrings.leaveDelegatesFailed);
      return;
    }
    if (!mounted) return;

    final options = [
      AppStrings.leaveDelegationEmpty,
      for (final delegate in delegates)
        if (delegate.name.isNotEmpty) delegate.name,
    ];
    final value = await showProfileOptions(
      context: context,
      title: AppStrings.leaveDelegationLabel,
      options: options,
      selected: _delegate?.name ?? '',
    );
    if (value == null || !mounted) return;

    LeaveDelegate? picked;
    for (final delegate in delegates) {
      if (delegate.name == value) {
        picked = delegate;
        break;
      }
    }
    setState(() => _delegate = picked);
  }

  Future<void> _pickAttachments() async {
    if (_pickingAttachment) return;
    setState(() => _pickingAttachment = true);

    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: _allowedExtensions.toList(growable: false),
        dialogTitle: AppStrings.leaveAttachmentLabel,
      );
      if (files.isEmpty || !mounted) return;

      final added = <LeaveAttachment>[];
      for (final file in files) {
        final bytes = await file.readAsBytes();
        // Keep a copy on the device so the attachment survives this widget; a
        // failed copy is logged and the in-memory bytes still work for the
        // upload that follows.
        final path = await AttachmentStore.instance.save(
          bytes: bytes,
          name: file.name,
        );
        added.add(
          LeaveAttachment(
            name: file.name,
            mimeType: _mimeTypeFor((file.extension ?? '').toLowerCase()),
            sizeBytes: bytes.length,
            bytes: bytes,
            path: path,
          ),
        );
      }

      if (!mounted) return;
      setState(() => _attachments = [..._attachments, ...added]);
    } on Object {
      if (mounted) _showMessage(AppStrings.leaveAttachmentPickFailed);
    } finally {
      if (mounted) setState(() => _pickingAttachment = false);
    }
  }

  void _removeAttachment(LeaveAttachment attachment) {
    final path = attachment.path;
    if (path != null) {
      unawaited(AttachmentStore.instance.delete(path));
    }
    setState(() {
      _attachments = [
        for (final item in _attachments)
          if (item != attachment) item,
      ];
    });
  }

  Future<void> _submit() async {
    if (_submitting) return;
    FocusScope.of(context).unfocus();

    final reason = _reason.text.trim();
    final errors = <String>{
      if (_leaveType == null) 'type',
      if (_startDate == null) 'start',
      if (_endDate == null) 'end',
      if (reason.isEmpty) 'reason',
    };
    setState(() => _errors = errors);

    if (errors.isNotEmpty) {
      _showMessage(AppStrings.leaveRequiredField);
      return;
    }

    setState(() => _submitting = true);
    try {
      final repository = ref.read(leaveRepositoryProvider);
      final attachmentNames = _attachments.isEmpty
          ? const <String>[]
          : await repository.uploadAttachments(_attachments);

      final result = await repository.create(
        startDate: _startDate!,
        endDate: _endDate!,
        title: _leaveType,
        reason: reason,
        delegateUserId: _delegate?.id,
        attachmentNames: attachmentNames,
      );
      if (!mounted) return;

      // Back to the list, handing it the month of the new request and the
      // middleware's own message. `totalDays` and the stored title come from
      // the created row, not the form.
      final request = result.request;
      final month = DateTime(request.startDate.year, request.startDate.month);
      final value = (request: request, month: month, message: result.message);
      if (context.canPop()) {
        context.pop(value);
      } else {
        context.go(Routes.leaveRequest);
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
      'webp' => 'image/webp',
      'doc' => 'application/msword',
      'docx' => 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      _ => 'application/octet-stream',
    };
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    // Watching here is what starts the delegate request when the form opens.
    ref.watch(leaveDelegatesProvider);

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
              title: AppStrings.leaveCreateTitle,
              subtitle: AppStrings.leaveCreateSubtitle,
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
                          AppStrings.leaveFormTitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppPalette.ink,
                          ),
                        ),
                        const SizedBox(height: 20),
                        LeaveSelectField(
                          label: AppStrings.leaveTypeFieldLabel,
                          placeholder: AppStrings.leaveTypeLabel,
                          value: _leaveType,
                          hasError: _errors.contains('type'),
                          onTap: _pickLeaveType,
                        ),
                        const SizedBox(height: 22),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: LeaveDateField(
                                label: AppStrings.leaveStartDateLabel,
                                placeholder: AppStrings.leaveDatePlaceholder,
                                value: _startDate == null
                                    ? null
                                    : AppStrings.formatDateNumeric(_startDate!),
                                hasError: _errors.contains('start'),
                                onTap: () => _pickDate(isStart: true),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: LeaveDateField(
                                label: AppStrings.leaveEndDateLabel,
                                placeholder: AppStrings.leaveDatePlaceholder,
                                value: _endDate == null
                                    ? null
                                    : AppStrings.formatDateNumeric(_endDate!),
                                hasError: _errors.contains('end'),
                                onTap: () => _pickDate(isStart: false),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        LeaveSelectField(
                          label: AppStrings.leaveDelegationLabel,
                          placeholder: AppStrings.leaveDelegationHint,
                          value: _delegate?.name,
                          leadingIcon: Icons.person_outline_rounded,
                          onTap: _pickDelegation,
                        ),
                        const SizedBox(height: 22),
                        LeaveReasonField(
                          label: AppStrings.leaveReasonLabel,
                          controller: _reason,
                          hint: AppStrings.leaveReasonHint,
                          hasError: _errors.contains('reason'),
                          onChanged: (_) => _clear('reason'),
                        ),
                        const SizedBox(height: 22),
                        const LeaveFormLabel(
                          label: AppStrings.leaveAttachmentLabel,
                          suffix: AppStrings.leaveOptional,
                        ),
                        const SizedBox(height: 10),
                        LeaveAttachmentField(
                          attachments: _attachments,
                          hasError: _errors.contains('attachment'),
                          onPick: _pickingAttachment ? () {} : _pickAttachments,
                          onRemove: _removeAttachment,
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    ProfileSaveSection(
                      label: AppStrings.leaveSubmit,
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
      context.go(Routes.leaveRequest);
    }
  }
}

/// Flat white card with a thin border, matching the create-form mock.
class _FormCard extends StatelessWidget {
  const _FormCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(21, 18, 21, 22),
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
