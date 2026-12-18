import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../data/opportunity_fixtures.dart';
import '../../domain/entities/opportunity.dart';
import '../../domain/entities/opportunity_task.dart';
import '../../opportunity_providers.dart';
import '../widgets/opportunity_form_fields.dart';
import '../widgets/opportunity_task_widgets.dart';

/// Form for adding or editing a task of one opportunity.
///
/// Saving writes to the repository (encrypted SQLite in production) and pops
/// `true`; the table that opened the form refreshes itself.
class OpportunityTaskCreatePage extends ConsumerStatefulWidget {
  const OpportunityTaskCreatePage({
    required this.opportunityId,
    this.initialTask,
    super.key,
  });

  final String opportunityId;

  /// When set the form edits this task instead of creating a new one.
  final OpportunityTask? initialTask;

  @override
  ConsumerState<OpportunityTaskCreatePage> createState() =>
      _OpportunityTaskCreatePageState();
}

class _OpportunityTaskCreatePageState
    extends ConsumerState<OpportunityTaskCreatePage> {
  final _title = TextEditingController();
  final _reminder = TextEditingController();
  final _duration = TextEditingController();
  final _description = TextEditingController();
  late final TextEditingController _document;

  late OpportunityTaskType _type;
  late OpportunityTaskStatus _status;
  late DateTime _startDate;
  DateTime? _dueDate;
  late String _startTime;
  late String? _assignee;
  late String? _pic;
  late String? _organization;
  late String? _opportunityId;

  List<Opportunity> _opportunities = const [];
  Set<String> _errors = {};
  bool _saving = false;

  bool get _isEditing => widget.initialTask != null;

  @override
  void initState() {
    super.initState();
    final task = widget.initialTask;

    _document = TextEditingController(text: task?.documentNumber ?? '');
    _title.text = task?.title ?? '';
    _reminder.text = task?.reminder ?? OpportunityFixtures.defaultTaskReminder;
    _duration.text = task?.duration ?? OpportunityFixtures.defaultTaskDuration;
    _description.text = task?.description ?? '';

    _type = task?.type ?? OpportunityTaskType.meeting;
    _status = task?.status ?? OpportunityTaskStatus.planned;
    _startDate = task?.startDate ?? DateUtils.dateOnly(DateTime.now());
    _dueDate = task?.dueDate;
    _startTime = task?.startTime ?? OpportunityFixtures.defaultTaskTime;
    _assignee = task?.assignee ?? OpportunityFixtures.defaultTaskUser;
    _pic = task?.pic ?? OpportunityFixtures.defaultTaskPic;
    _organization = task?.organization;
    _opportunityId = task?.opportunityId ?? widget.opportunityId;

    if (!_isEditing) _loadDocumentNumber();
    _loadOpportunities();
  }

  Future<void> _loadDocumentNumber() async {
    try {
      final number = await ref
          .read(opportunityRepositoryProvider)
          .nextTaskDocumentNumber();
      if (!mounted) return;
      _document.text = number;
    } on Object {
      if (mounted) _showMessage(AppStrings.unknown);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _reminder.dispose();
    _duration.dispose();
    _description.dispose();
    _document.dispose();
    super.dispose();
  }

  /// Fills the organisation and the opportunity picker, and resolves an
  /// opportunity-linked organisation when the task did not carry one.
  Future<void> _loadOpportunities() async {
    final repository = ref.read(opportunityRepositoryProvider);
    final rows = await repository.history();
    final current = await repository.detail(widget.opportunityId);
    if (!mounted) return;

    setState(() {
      _opportunities = rows;
      _organization ??=
          current?.organization ?? OpportunityFixtures.organizations.first;
      _opportunityId ??= current?.id ?? widget.opportunityId;
    });
  }

  void _clear(String field) {
    if (!_errors.contains(field)) return;
    setState(() => _errors = {..._errors}..remove(field));
  }

  Future<void> _pickOrganization() async {
    final value = await showOpportunityPicker(
      context: context,
      title: AppStrings.opportunityTaskOrganizationLabel,
      hint: AppStrings.opportunityTaskOrganizationLabel,
      options: OpportunityFixtures.organizations,
      selected: _organization,
    );
    if (value == null || !mounted) return;
    setState(() => _organization = value);
  }

  Future<void> _pickStatus() async {
    final value = await showOpportunityPicker(
      context: context,
      title: AppStrings.opportunityTaskStatusLabel,
      hint: AppStrings.opportunityTaskFormMainSection,
      options: [
        for (final status in OpportunityTaskStatus.values) status.label,
      ],
      selected: _status.label,
    );
    if (value == null || !mounted) return;
    setState(() {
      _status = OpportunityTaskStatus.values.firstWhere(
        (status) => status.label == value,
      );
    });
  }

  Future<void> _pickPerson({required bool isPic}) async {
    final value = await showOpportunityPicker(
      context: context,
      title: isPic
          ? AppStrings.opportunityTaskPicLabel
          : AppStrings.opportunityTaskUserLabel,
      hint: isPic
          ? AppStrings.opportunityTaskPicHint
          : AppStrings.opportunityTaskUserHint,
      options: OpportunityFixtures.people,
      selected: isPic ? _pic : _assignee,
    );
    if (value == null || !mounted) return;
    setState(() {
      if (isPic) {
        _pic = value;
      } else {
        _assignee = value;
      }
    });
  }

  Future<void> _pickOpportunity() async {
    final labels = [for (final item in _opportunities) _labelFor(item)];
    if (labels.isEmpty) return;

    final value = await showOpportunityPicker(
      context: context,
      title: AppStrings.opportunityTaskOpportunityLabel,
      hint: AppStrings.opportunityTaskOpportunityHint,
      options: labels,
      selected: _selectedOpportunityLabel,
      emptyLabel: AppStrings.opportunityEmpty,
    );
    if (value == null || !mounted) return;

    for (final item in _opportunities) {
      if (_labelFor(item) == value) {
        setState(() {
          _opportunityId = item.id;
          _errors = {..._errors}..remove('opportunity');
        });
        break;
      }
    }
  }

  Future<void> _pickStartDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
      helpText: AppStrings.opportunityTaskStartLabel,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _startDate = DateUtils.dateOnly(picked);
      if (_dueDate != null && _dueDate!.isBefore(_startDate)) {
        _dueDate = null;
      }
    });
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? _startDate,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
      helpText: AppStrings.opportunityTaskTargetLabel,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dueDate = DateUtils.dateOnly(picked);
      _errors = {..._errors}..remove('due');
    });
  }

  Future<void> _pickTime() async {
    final parts = _startTime.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts.first) ?? 10,
      minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
    );
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      helpText: AppStrings.opportunityTaskTimeLabel,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _startTime =
          '${picked.hour.toString().padLeft(2, '0')}:'
          '${picked.minute.toString().padLeft(2, '0')}';
    });
  }

  String _labelFor(Opportunity opportunity) =>
      '${opportunity.code} · ${opportunity.name}';

  String? get _selectedOpportunityLabel {
    for (final item in _opportunities) {
      if (item.id == _opportunityId) return _labelFor(item);
    }
    return null;
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();

    final title = _title.text.trim();
    final reminder = _reminder.text.trim();
    final duration = _duration.text.trim();
    final description = _description.text.trim();
    final due = _dueDate;
    final errors = <String>{
      if (title.isEmpty) 'title',
      if (due == null) 'due',
      if (due != null && due.isBefore(_startDate)) 'due',
      if (reminder.isEmpty) 'reminder',
      if (duration.isEmpty) 'duration',
      if (description.isEmpty) 'description',
      if (_opportunityId == null) 'opportunity',
    };
    setState(() => _errors = errors);

    if (errors.isNotEmpty) {
      _showMessage(
        due != null && due.isBefore(_startDate)
            ? AppStrings.opportunityTaskDateInvalid
            : AppStrings.opportunityTaskRequired,
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final task = _isEditing
          ? widget.initialTask!.copyWith(
              documentNumber: _document.text.trim(),
              organization: _organization ?? '',
              title: title,
              type: _type,
              status: _status,
              startDate: _startDate,
              dueDate: due,
              startTime: _startTime,
              reminder: reminder,
              duration: duration,
              assignee: _assignee ?? '',
              pic: _pic ?? '',
              opportunityId: _opportunityId,
              description: description,
            )
          : OpportunityTask(
              id: 'tsk-${DateTime.now().microsecondsSinceEpoch}',
              documentNumber: _document.text.trim(),
              organization: _organization ?? '',
              title: title,
              type: _type,
              status: _status,
              startDate: _startDate,
              dueDate: due!,
              startTime: _startTime,
              reminder: reminder,
              duration: duration,
              assignee: _assignee ?? '',
              pic: _pic ?? '',
              opportunityId: _opportunityId!,
              description: description,
              createdAt: DateTime.now(),
            );

      final targetId = task.opportunityId;
      if (_isEditing) {
        final initial = widget.initialTask!;
        await ref
            .read(opportunityTasksProvider(targetId).notifier)
            .updateTask(task);
        if (initial.opportunityId != targetId) {
          ref
              .read(opportunityTasksProvider(initial.opportunityId).notifier)
              .removeTaskFromState(initial.id);
        }
      } else {
        await ref
            .read(opportunityTasksProvider(targetId).notifier)
            .saveTask(task);
      }
      if (!mounted) return;
      _leave(saved: true);
    } on Object {
      if (mounted) _showMessage(AppStrings.opportunityTaskActionFailed);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _leave({bool saved = false}) {
    if (context.canPop()) {
      context.pop(saved);
    } else {
      context.go(Routes.opportunityDetailPath(widget.opportunityId));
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
    final due = _dueDate;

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
              title: _isEditing
                  ? AppStrings.opportunityTaskEditTitle
                  : AppStrings.opportunityTaskCreateTitle,
              subtitle: _isEditing
                  ? AppStrings.opportunityTaskEditSubtitle
                  : AppStrings.opportunityTaskCreateSubtitle,
              topInset: topInset,
              subtitleIndent: false,
              onBack: () => _leave(),
            ),
            Expanded(
              child: SafeArea(
                top: false,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                  children: [
                    OpportunityFormCard(
                      title: AppStrings.opportunityTaskFormMainSection,
                      children: [
                        OpportunitySelectField(
                          label: AppStrings.opportunityTaskOrganizationLabel,
                          hint: AppStrings.opportunityTaskOrganizationLabel,
                          value: _organization,
                          onTap: _pickOrganization,
                        ),
                        OpportunityTextField(
                          label: AppStrings.opportunityTaskDocumentLabel,
                          hint: AppStrings.opportunityTaskDocumentLabel,
                          controller: _document,
                          isRequired: true,
                          readOnly: true,
                          filled: true,
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const OpportunityFieldLabel(
                              label: AppStrings.opportunityTaskTypeLabel,
                              isRequired: true,
                            ),
                            const SizedBox(height: 8),
                            OpportunityTaskTypeSelector(
                              value: _type,
                              onChanged: (type) => setState(() => _type = type),
                            ),
                          ],
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: OpportunityDateField(
                                label: AppStrings.opportunityTaskStartLabel,
                                value: AppStrings.formatDateNumeric(_startDate),
                                isRequired: true,
                                onTap: _pickStartDate,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: OpportunitySelectField(
                                label: AppStrings.opportunityTaskStatusLabel,
                                hint: AppStrings.opportunityTaskFormMainSection,
                                value: _status.label,
                                isRequired: true,
                                onTap: _pickStatus,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: OpportunitySelectField(
                                label: AppStrings.opportunityTaskUserLabel,
                                hint: AppStrings.opportunityTaskUserHint,
                                value: _assignee,
                                isRequired: true,
                                onTap: () => _pickPerson(isPic: false),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: OpportunitySelectField(
                                label: AppStrings.opportunityTaskPicLabel,
                                hint: AppStrings.opportunityTaskPicHint,
                                value: _pic,
                                isRequired: true,
                                onTap: () => _pickPerson(isPic: true),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    OpportunityFormCard(
                      title: AppStrings.opportunityTaskFormDetailSection,
                      children: [
                        OpportunityTextField(
                          label: AppStrings.opportunityTaskTitleLabel,
                          hint: AppStrings.opportunityTaskTitleHint,
                          controller: _title,
                          isRequired: true,
                          hasError: _errors.contains('title'),
                          onChanged: (_) => _clear('title'),
                        ),
                        OpportunitySelectField(
                          label: AppStrings.opportunityTaskOpportunityLabel,
                          hint: AppStrings.opportunityTaskOpportunityHint,
                          value: _selectedOpportunityLabel,
                          isRequired: true,
                          hasError: _errors.contains('opportunity'),
                          onTap: _pickOpportunity,
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: OpportunityDateField(
                                label: AppStrings.opportunityTaskTimeLabel,
                                value:
                                    '$_startTime '
                                    '${AppStrings.opportunityTaskTimeSuffix}',
                                isRequired: true,
                                icon: Icons.access_time_rounded,
                                onTap: _pickTime,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: OpportunityDateField(
                                label: AppStrings.opportunityTaskTargetLabel,
                                value: due == null
                                    ? null
                                    : AppStrings.formatDateNumeric(due),
                                isRequired: true,
                                hasError: _errors.contains('due'),
                                onTap: _pickDueDate,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: OpportunityTextField(
                                label: AppStrings.opportunityTaskReminderLabel,
                                hint: AppStrings.opportunityTaskReminderHint,
                                controller: _reminder,
                                isRequired: true,
                                hasError: _errors.contains('reminder'),
                                onChanged: (_) => _clear('reminder'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: OpportunityTextField(
                                label: AppStrings.opportunityTaskDurationLabel,
                                hint: AppStrings.opportunityTaskDurationHint,
                                controller: _duration,
                                isRequired: true,
                                hasError: _errors.contains('duration'),
                                onChanged: (_) => _clear('duration'),
                              ),
                            ),
                          ],
                        ),
                        OpportunityTextField(
                          label: AppStrings.opportunityTaskDescriptionLabel,
                          hint: AppStrings.opportunityTaskDescriptionHint,
                          controller: _description,
                          isRequired: true,
                          hasError: _errors.contains('description'),
                          maxLines: 4,
                          onChanged: (_) => _clear('description'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 50,
                      child: FilledButton(
                        onPressed: _saving ? null : _save,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppPalette.accent,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                _isEditing
                                    ? AppStrings.opportunityTaskSaveChanges
                                    : AppStrings.opportunityTaskSubmit,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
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
}
