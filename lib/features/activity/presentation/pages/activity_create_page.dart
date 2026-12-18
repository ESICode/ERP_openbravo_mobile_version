import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../../leave/presentation/widgets/leave_form_fields.dart';
import '../../../profile/presentation/widgets/profile_save_section.dart';
import '../../activity_providers.dart';
import '../../domain/entities/activity.dart';
import '../../domain/entities/activity_employee.dart';
import '../widgets/activity_widgets.dart';

/// Form for a new activity.
class ActivityCreatePage extends ConsumerStatefulWidget {
  const ActivityCreatePage({super.key});

  @override
  ConsumerState<ActivityCreatePage> createState() => _ActivityCreatePageState();
}

class _ActivityCreatePageState extends ConsumerState<ActivityCreatePage> {
  final _title = TextEditingController();
  final _description = TextEditingController();

  late DateTime _startDate = DateUtils.dateOnly(DateTime.now());
  DateTime? _targetDate;
  ActivityPriority _priority = ActivityPriority.medium;
  List<ActivityEmployee> _assignees = const [];
  Set<String> _errors = {};
  bool _submitting = false;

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

  Future<void> _pickStartDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
      helpText: AppStrings.activityStartDateLabel,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _startDate = DateUtils.dateOnly(picked);
      if (_targetDate != null && _targetDate!.isBefore(_startDate)) {
        _targetDate = null;
      }
      _errors = {..._errors}..remove('start');
    });
  }

  Future<void> _pickTargetDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDate ?? _startDate,
      firstDate: _startDate,
      lastDate: DateTime(now.year + 3),
      helpText: AppStrings.activityTargetDateLabel,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _targetDate = DateUtils.dateOnly(picked);
      _errors = {..._errors}..remove('target');
    });
  }

  Future<void> _submit() async {
    if (_submitting) return;
    FocusScope.of(context).unfocus();

    final title = _title.text.trim();
    final errors = <String>{
      if (title.isEmpty) 'title',
      if (_targetDate == null) 'target',
      if (_targetDate != null && _targetDate!.isBefore(_startDate)) 'target',
    };
    setState(() => _errors = errors);

    if (errors.isNotEmpty) {
      _showMessage(
        errors.contains('target') && _targetDate != null
            ? AppStrings.activityDateInvalid
            : AppStrings.activityRequiredField,
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final activity = await ref
          .read(activityRepositoryProvider)
          .create(
            title: title,
            description: _description.text.trim(),
            startDate: _startDate,
            targetDueDate: _targetDate!,
            priority: _priority,
            assignedEmployeeIds: [
              for (final employee in _assignees)
                if (employee.id.isNotEmpty) employee.id,
            ],
          );
      if (!mounted) return;
      final value = (
        activity: activity,
        message: AppStrings.activityCreateSuccess,
      );
      if (context.canPop()) {
        context.pop(value);
      } else {
        context.go(Routes.activity);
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
              title: AppStrings.activityCreateTitle,
              subtitle: AppStrings.activityCreateSubtitle,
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
                          AppStrings.activityFormTitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppPalette.ink,
                          ),
                        ),
                        const SizedBox(height: 21),
                        const ActivityReadOnlyField(
                          label: AppStrings.activityIdLabel,
                          value: AppStrings.activityIdAuto,
                        ),
                        const SizedBox(height: 18),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: LeaveDateField(
                                label: AppStrings.activityStartDateLabel,
                                placeholder: AppStrings.leaveDatePlaceholder,
                                value: AppStrings.formatDateNumeric(_startDate),
                                hasError: _errors.contains('start'),
                                onTap: _pickStartDate,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: LeaveDateField(
                                label: AppStrings.activityTargetDateLabel,
                                placeholder: AppStrings.leaveDatePlaceholder,
                                value: _targetDate == null
                                    ? null
                                    : AppStrings.formatDateNumeric(
                                        _targetDate!,
                                      ),
                                hasError: _errors.contains('target'),
                                onTap: _pickTargetDate,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        ActivityPrioritySelector(
                          value: _priority,
                          onChanged: (value) =>
                              setState(() => _priority = value),
                        ),
                        const SizedBox(height: 18),
                        ActivityTextField(
                          label: AppStrings.activityTitleLabel,
                          controller: _title,
                          hint: AppStrings.activityTitleHint,
                          hasError: _errors.contains('title'),
                          onChanged: (_) => _clear('title'),
                        ),
                        const SizedBox(height: 18),
                        ActivityTextArea(
                          label: AppStrings.activityDescriptionLabel,
                          controller: _description,
                          hint: AppStrings.activityDescriptionHint,
                        ),
                        const SizedBox(height: 18),
                        ActivityAssigneeField(
                          selected: _assignees,
                          onChanged: (value) =>
                              setState(() => _assignees = value),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    ProfileSaveSection(
                      label: AppStrings.activitySubmit,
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
      context.go(Routes.activity);
    }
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
