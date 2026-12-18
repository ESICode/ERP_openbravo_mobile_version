import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/error/error_mapper.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../../auth/presentation/state/auth_controller.dart';
import '../../activity_providers.dart';
import '../../domain/entities/activity.dart';
import '../../domain/entities/activity_employee.dart';
import '../../domain/entities/activity_task.dart';
import '../widgets/activity_task_widgets.dart';
import '../widgets/activity_widgets.dart';

/// Read-only detail of one activity, its assignees and its tasks.
class ActivityDetailPage extends ConsumerWidget {
  const ActivityDetailPage({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topInset = MediaQuery.paddingOf(context).top;
    final detail = ref.watch(activityDetailProvider(id));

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
              title: AppStrings.activityDetailTitle,
              subtitle: AppStrings.activityDetailSubtitle,
              topInset: topInset,
              subtitleIndent: false,
              onBack: () => _back(context),
            ),
            Expanded(
              child: detail.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => _ErrorBlock(
                  message: failureMessage(error),
                  onRetry: () => ref.invalidate(activityDetailProvider(id)),
                ),
                data: (value) => SafeArea(
                  top: false,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 22, 16, 28),
                    children: [
                      _DetailCard(
                        activity: value.activity,
                        assignees: value.assignees,
                      ),
                      const SizedBox(height: 22),
                      ActivityTaskSection(
                        activityId: value.activity.id,
                        tasks: value.tasks,
                        onAddTask: () =>
                            _openAddTask(context, ref, value.activity.id),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> _openAddTask(
    BuildContext context,
    WidgetRef ref,
    String activityId,
  ) async {
    final result = await context.push<Object?>(
      Routes.activityTaskCreatePath(activityId),
    );
    if (!context.mounted || result == null) return;
    if (result is ({ActivityTask task, String message})) {
      await ref
          .read(activityDetailProvider(activityId).notifier)
          .addTask(result.task);
      if (!context.mounted) return;
      if (result.message.trim().isNotEmpty) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(result.message)));
      }
      return;
    }
    if (result is String && result.trim().isNotEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(result)));
    }
  }

  static void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.activity);
    }
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({required this.activity, required this.assignees});

  final Activity activity;
  final List<ActivityEmployee> assignees;

  @override
  Widget build(BuildContext context) {
    final description = activity.description.trim().isEmpty
        ? AppStrings.activityNoDescription
        : activity.description;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppPalette.cardBorder),
        boxShadow: AppPalette.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Align(
            alignment: Alignment.center,
            child: Text(
              AppStrings.activityCardTitle,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                height: 1.2,
                color: AppPalette.ink,
              ),
            ),
          ),
          const SizedBox(height: 16),
          const _SectionTitle(AppStrings.activityInfoSection),
          const SizedBox(height: 8),
          _InfoTable(
            entries: [
              _InfoEntry(
                icon: Icons.assignment_outlined,
                label: AppStrings.activityIdRowLabel,
                value: activity.displayId.trim().isEmpty
                    ? '-'
                    : activity.displayId,
              ),
              _InfoEntry(
                icon: Icons.calendar_today_outlined,
                label: AppStrings.activityStartDateRowLabel,
                value: AppStrings.formatDate(activity.startDate),
              ),
              _InfoEntry(
                icon: Icons.calendar_today_outlined,
                label: AppStrings.activityTargetDateRowLabel,
                value: AppStrings.formatDate(activity.targetDueDate),
              ),
              _InfoEntry(
                icon: Icons.flag_outlined,
                label: AppStrings.activityPriorityRowLabel,
                value: activity.priority.label,
                valueWidget: Text(
                  activity.priority.label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    height: 1.45,
                    color: activity.priority.foreground,
                  ),
                ),
              ),
              _InfoEntry(
                icon: Icons.person_outline_rounded,
                label: AppStrings.activityPicLabel,
                value: activity.picName.trim().isEmpty ? '-' : activity.picName,
              ),
              _InfoEntry(
                icon: Icons.person_outline_rounded,
                label: AppStrings.activityTitleRowLabel,
                value: activity.title.trim().isEmpty
                    ? AppStrings.activity
                    : activity.title,
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppPalette.cardBorder),
          const SizedBox(height: 14),
          const _SectionTitle(AppStrings.activityDescriptionSection),
          const SizedBox(height: 6),
          Text(
            description,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.5,
              color: AppPalette.ink,
            ),
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppPalette.cardBorder),
          const SizedBox(height: 14),
          const _SectionTitle(AppStrings.activityAssigneesSection),
          const SizedBox(height: 8),
          _AssigneesSection(activity: activity, assignees: assignees),
        ],
      ),
    );
  }
}

/// Assignee chips with an optional remove action for the activity creator.
class _AssigneesSection extends ConsumerStatefulWidget {
  const _AssigneesSection({required this.activity, required this.assignees});

  final Activity activity;
  final List<ActivityEmployee> assignees;

  @override
  ConsumerState<_AssigneesSection> createState() => _AssigneesSectionState();
}

class _AssigneesSectionState extends ConsumerState<_AssigneesSection> {
  String? _removingId;

  bool get _canManage {
    if (widget.activity.isCreator) return true;

    // Older responses omit `creator`; the PIC id is the same account.
    final userId = ref.watch(currentSessionProvider)?.userId.trim() ?? '';
    final picId = widget.activity.picId.trim();
    return userId.isNotEmpty && picId.isNotEmpty && picId == userId;
  }

  Future<void> _remove(ActivityEmployee employee) async {
    if (_removingId != null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(AppStrings.activityRemoveAssigneeConfirmTitle),
        content: Text(
          AppStrings.activityRemoveAssigneeConfirmMessage(employee.displayName),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppPalette.danger),
            child: const Text(AppStrings.activityRemoveAssigneeAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    setState(() => _removingId = employee.id);

    try {
      await ref
          .read(activityDetailProvider(widget.activity.id).notifier)
          .removeAssignee(employee);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(AppStrings.activityRemoveAssigneeSuccess),
          ),
        );
    } on Object catch (error) {
      final message = error is Failure
          ? error.message
          : AppStrings.activityRemoveAssigneeFailed;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _removingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.assignees.isEmpty) {
      return const Text(
        AppStrings.activityNoAssignees,
        style: TextStyle(fontSize: 12.5, color: AppPalette.muted),
      );
    }

    final canManage = _canManage;
    return Wrap(
      spacing: 7,
      runSpacing: 7,
      children: [
        for (final employee in widget.assignees)
          Container(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
            decoration: BoxDecoration(
              color: AppPalette.iconTile,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.person_outline_rounded,
                  size: 14,
                  color: AppPalette.accent,
                ),
                const SizedBox(width: 5),
                Text(
                  employee.displayName,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppPalette.accent,
                  ),
                ),
                if (canManage) ...[
                  const SizedBox(width: 4),
                  if (_removingId == employee.id)
                    const SizedBox.square(
                      dimension: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.6,
                        color: AppPalette.accent,
                      ),
                    )
                  else
                    IconButton(
                      onPressed: () => _remove(employee),
                      tooltip: AppStrings.activityRemoveAssignee,
                      icon: const Icon(Icons.close_rounded, size: 14),
                      color: AppPalette.accent,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 18,
                        height: 18,
                      ),
                      splashRadius: 14,
                    ),
                ],
              ],
            ),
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
        padding: const EdgeInsets.all(24),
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
              style: const TextStyle(fontSize: 13, color: AppPalette.muted),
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: AppPalette.ink,
      ),
    );
  }
}

class _InfoEntry {
  const _InfoEntry({
    required this.icon,
    required this.label,
    required this.value,
    this.valueWidget,
  });

  final IconData icon;
  final String label;
  final String value;

  /// Optional custom value, e.g. the colored priority text.
  final Widget? valueWidget;
}

/// The "Informasi pengajuan" block, matching the activity detail mock.
class _InfoTable extends StatelessWidget {
  const _InfoTable({required this.entries});

  final List<_InfoEntry> entries;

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
                padding: const EdgeInsets.only(right: 6, top: 5, bottom: 5),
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
                padding: EdgeInsets.only(right: 8, top: 5, bottom: 5),
                child: Text(
                  ':',
                  style: TextStyle(fontSize: 12.5, color: AppPalette.ink),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child:
                    entry.valueWidget ??
                    Text(
                      entry.value,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        height: 1.45,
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
