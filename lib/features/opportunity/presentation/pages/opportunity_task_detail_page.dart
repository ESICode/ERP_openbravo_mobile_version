import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../domain/entities/opportunity_task.dart';
import '../../opportunity_providers.dart';

/// Read-only detail of one sales task, matching the "Detail task" mock.
class OpportunityTaskDetailPage extends ConsumerWidget {
  const OpportunityTaskDetailPage({
    required this.opportunityId,
    required this.taskId,
    this.preview,
    super.key,
  });

  final String opportunityId;
  final String taskId;

  /// Row passed by the task table so the page renders before the provider
  /// resolves.
  final OpportunityTask? preview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topInset = MediaQuery.paddingOf(context).top;
    final tasks = ref.watch(opportunityTasksProvider(opportunityId));
    final task = _find(tasks.value) ?? preview;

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
              title: AppStrings.opportunityTaskDetailTitle,
              subtitle: AppStrings.opportunityTaskDetailSubtitle,
              topInset: topInset,
              subtitleIndent: false,
              onBack: () => _back(context),
            ),
            Expanded(
              child: task == null
                  ? tasks.isLoading
                        ? const Center(
                            child: CircularProgressIndicator(
                              color: AppPalette.accent,
                            ),
                          )
                        : _MissingTask(onBack: () => _back(context))
                  : SafeArea(top: false, child: _TaskDetailBody(task: task)),
            ),
          ],
        ),
      ),
    );
  }

  OpportunityTask? _find(List<OpportunityTask>? tasks) {
    if (tasks == null) return null;
    for (final task in tasks) {
      if (task.id == taskId) return task;
    }
    return null;
  }

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.opportunityDetailPath(opportunityId));
    }
  }
}

class _TaskDetailBody extends ConsumerWidget {
  const _TaskDetailBody({required this.task});

  final OpportunityTask task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final opportunity = ref.watch(
      opportunityDetailProvider(task.opportunityId),
    );
    final opportunityLabel = switch (opportunity.value) {
      final value? => '${value.code} · ${value.name}',
      null => task.opportunityId,
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppPalette.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  AppStrings.formatDate(task.createdAt),
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppPalette.faint,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Divider(height: 1, thickness: 1, color: Color(0xFFEFF3F9)),
              const SizedBox(height: 18),
              const _SectionTitle(AppStrings.opportunityInfoSection),
              const SizedBox(height: 12),
              _InfoRow(
                label: AppStrings.opportunityTaskDocumentLabel,
                value: _value(task.documentNumber),
              ),
              _InfoRow(
                label: AppStrings.opportunityTaskOrganizationLabel,
                value: _value(task.organization),
              ),
              _InfoRow(
                label: AppStrings.opportunityTaskTypeLabel,
                value: task.type.label,
              ),
              _InfoRow(
                label: AppStrings.opportunityTaskStartLabel,
                value: AppStrings.formatDate(task.startDate),
              ),
              _InfoRow(
                label: AppStrings.opportunityTaskStatusLabel,
                value: task.status.label,
              ),
              _InfoRow(
                label: AppStrings.opportunityTaskUserLabel,
                value: _value(task.assignee),
              ),
              _InfoRow(
                label: AppStrings.opportunityTaskPicLabel,
                value: _value(task.pic),
              ),
              const SizedBox(height: 18),
              const Divider(height: 1, thickness: 1, color: Color(0xFFEFF3F9)),
              const SizedBox(height: 18),
              const _SectionTitle(AppStrings.opportunityTaskDetailAdditional),
              const SizedBox(height: 12),
              _InfoRow(
                label: AppStrings.opportunityTaskTitleLabel,
                value: _value(task.title),
              ),
              _InfoRow(
                label: AppStrings.opportunityTaskOpportunityLabel,
                value: opportunityLabel,
              ),
              _InfoRow(
                label: AppStrings.opportunityTaskTimeLabel,
                value:
                    '${task.startTime} ${AppStrings.opportunityTaskTimeSuffix}',
              ),
              _InfoRow(
                label: AppStrings.opportunityTaskTargetLabel,
                value: AppStrings.formatDate(task.dueDate),
              ),
              _InfoRow(
                label: AppStrings.opportunityTaskReminderLabel,
                value: _value(task.reminder),
              ),
              _InfoRow(
                label: AppStrings.opportunityTaskDurationLabel,
                value: _value(task.duration),
              ),
              const SizedBox(height: 18),
              const Divider(height: 1, thickness: 1, color: Color(0xFFEFF3F9)),
              const SizedBox(height: 18),
              const _SectionTitle(AppStrings.opportunityTaskDescriptionSection),
              const SizedBox(height: 10),
              Text(
                _value(task.description),
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.6,
                  color: AppPalette.muted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static String _value(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? AppStrings.unknownValue : trimmed;
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: AppPalette.ink,
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.45,
                color: AppPalette.muted,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 6,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.45,
                fontWeight: FontWeight.w600,
                color: AppPalette.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MissingTask extends StatelessWidget {
  const _MissingTask({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.assignment_outlined,
              size: 44,
              color: AppPalette.faint,
            ),
            const SizedBox(height: 14),
            const Text(
              AppStrings.opportunityTaskNotFound,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppPalette.muted),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: onBack,
              child: const Text(AppStrings.opportunityBackToHistory),
            ),
          ],
        ),
      ),
    );
  }
}
