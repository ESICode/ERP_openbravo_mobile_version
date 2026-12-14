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
import '../../../leave/presentation/widgets/leave_form_fields.dart';
import '../../../profile/presentation/widgets/profile_save_section.dart';
import '../../activity_providers.dart';
import '../../domain/entities/activity_attachment.dart';
import '../widgets/activity_widgets.dart';

/// Form for a task inside one activity.
///
/// The id and start date are assigned by the backend, so they are shown
/// read-only; only the end date, title, description and attachment are sent.
class ActivityTaskCreatePage extends ConsumerStatefulWidget {
  const ActivityTaskCreatePage({required this.activityId, super.key});

  final String activityId;

  @override
  ConsumerState<ActivityTaskCreatePage> createState() =>
      _ActivityTaskCreatePageState();
}

class _ActivityTaskCreatePageState
    extends ConsumerState<ActivityTaskCreatePage> {
  static const Set<String> _allowedExtensions = {'pdf', 'png', 'jpg', 'jpeg'};
  static const int _maxBytes = 5 * 1024 * 1024;

  final _title = TextEditingController();
  final _description = TextEditingController();

  DateTime? _endDate;
  List<ActivityAttachment> _attachments = const [];
  Set<String> _errors = {};
  bool _submitting = false;
  bool _picking = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  void _clear(String field) {
    if (!_errors.contains(field)) return;
    setState(() => _errors = {..._errors}..remove(field));
  }

  Future<void> _pickEndDate() async {
    final now = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? now,
      firstDate: now,
      lastDate: DateTime(now.year + 3),
      helpText: AppStrings.activityTaskEndLabel,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _endDate = DateUtils.dateOnly(picked);
      _errors = {..._errors}..remove('end');
    });
  }

  Future<void> _pickAttachments() async {
    if (_picking) return;
    setState(() => _picking = true);

    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: _allowedExtensions.toList(growable: false),
        dialogTitle: AppStrings.activityTaskAttachmentLabel,
      );
      if (files.isEmpty || !mounted) return;

      final added = <ActivityAttachment>[];
      for (final file in files) {
        final bytes = await file.readAsBytes();
        if (bytes.length > _maxBytes) {
          _showMessage(AppStrings.activityAttachmentTooLarge);
          continue;
        }
        final path = await AttachmentStore.instance.save(
          bytes: bytes,
          name: file.name,
        );
        added.add(
          ActivityAttachment(
            name: file.name,
            mimeType: _mimeTypeFor((file.extension ?? '').toLowerCase()),
            sizeBytes: bytes.length,
            bytes: bytes,
            path: path,
          ),
        );
      }

      if (!mounted) return;
      if (added.isNotEmpty) {
        setState(() => _attachments = [..._attachments, ...added]);
      }
    } on Object {
      if (mounted) _showMessage(AppStrings.activityAttachmentPickFailed);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _removeAttachment(ActivityAttachment attachment) {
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

    final title = _title.text.trim();
    final description = _description.text.trim();
    final today = DateUtils.dateOnly(DateTime.now());
    final end = _endDate;
    final errors = <String>{
      if (title.isEmpty) 'title',
      if (description.isEmpty) 'description',
      if (end == null) 'end',
      if (end != null && end.isBefore(today)) 'end',
    };
    setState(() => _errors = errors);

    if (errors.isNotEmpty) {
      _showMessage(
        errors.contains('end') && end != null
            ? AppStrings.activityTaskDateInvalid
            : AppStrings.activityRequiredField,
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final repository = ref.read(activityRepositoryProvider);
      final attachmentNames = _attachments.isEmpty
          ? const <String>[]
          : await repository.uploadAttachments(_attachments);

      await repository.createTask(
        activityId: widget.activityId,
        title: title,
        description: description,
        plannedDueDate: end!,
        attachmentNames: attachmentNames,
      );
      if (!mounted) return;

      ref.invalidate(activityDetailProvider(widget.activityId));
      ref.invalidate(activityListProvider);
      if (context.canPop()) {
        context.pop(AppStrings.activityTaskCreateSuccess);
      } else {
        context.go(Routes.activityDetailPath(widget.activityId));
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
    final today = DateUtils.dateOnly(DateTime.now());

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
              title: AppStrings.activityTaskCreateTitle,
              subtitle: AppStrings.activityTaskCreateSubtitle,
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
                          AppStrings.activityTaskFormTitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppPalette.ink,
                          ),
                        ),
                        const SizedBox(height: 21),
                        const ActivityReadOnlyField(
                          label: AppStrings.activityTaskIdLabel,
                          value: AppStrings.activityTaskIdAuto,
                        ),
                        const SizedBox(height: 18),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _ReadOnlyDateField(
                                label: AppStrings.activityTaskStartLabel,
                                value: AppStrings.formatDateNumeric(today),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: LeaveDateField(
                                label: AppStrings.activityTaskEndLabel,
                                placeholder: AppStrings.leaveDatePlaceholder,
                                value: _endDate == null
                                    ? null
                                    : AppStrings.formatDateNumeric(_endDate!),
                                hasError: _errors.contains('end'),
                                onTap: _pickEndDate,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        ActivityTextField(
                          label: AppStrings.activityTaskTitleLabel,
                          controller: _title,
                          hint: AppStrings.activityTaskTitleHint,
                          hasError: _errors.contains('title'),
                          onChanged: (_) => _clear('title'),
                        ),
                        const SizedBox(height: 18),
                        ActivityTextArea(
                          label: AppStrings.activityTaskDescriptionLabel,
                          controller: _description,
                          hint: AppStrings.activityTaskDescriptionHint,
                          onChanged: (_) => _clear('description'),
                        ),
                        const SizedBox(height: 18),
                        const Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              AppStrings.activityTaskAttachmentLabel,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppPalette.muted,
                              ),
                            ),
                            SizedBox(width: 6),
                            Text(
                              AppStrings.leaveOptional,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: AppPalette.faint,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ActivityAttachmentField(
                          attachments: _attachments,
                          onPick: _pickAttachments,
                          onRemove: _removeAttachment,
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    ProfileSaveSection(
                      label: AppStrings.activityTaskSubmit,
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

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.activityDetailPath(widget.activityId));
    }
  }
}

/// Date box that only displays the backend-controlled start date.
class _ReadOnlyDateField extends StatelessWidget {
  const _ReadOnlyDateField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LeaveFormLabel(label: label),
        const SizedBox(height: 10),
        Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppPalette.field,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppPalette.fieldBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w500,
                    color: AppPalette.muted,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.calendar_today_outlined,
                size: 18,
                color: AppPalette.faint,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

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
