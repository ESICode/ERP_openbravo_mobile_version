import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/error/error_mapper.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../activity_providers.dart';
import '../../domain/entities/activity_task.dart';
import 'activity_widgets.dart';

extension ActivityTaskStatusStyleX on ActivityTaskStatus {
  Color get background => switch (this) {
    ActivityTaskStatus.pending => const Color(0xFFF1F5F9),
    ActivityTaskStatus.inProgress => const Color(0xFFFFF4E4),
    ActivityTaskStatus.completed => AppPalette.successSurface,
    ActivityTaskStatus.cancelled => const Color(0xFFF1F5F9),
  };

  Color get foreground => switch (this) {
    ActivityTaskStatus.pending => AppPalette.muted,
    ActivityTaskStatus.inProgress => const Color(0xFFD98A1F),
    ActivityTaskStatus.completed => AppPalette.success,
    ActivityTaskStatus.cancelled => AppPalette.muted,
  };
}

/// Status chip used in the task table and the task detail page.
class ActivityTaskStatusPill extends StatelessWidget {
  const ActivityTaskStatusPill({required this.status, super.key});

  final ActivityTaskStatus status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: status.background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: status.foreground,
        ),
      ),
    );
  }
}

/// The task list below the activity detail card: header with the add button and
/// a horizontally scrollable table.
class ActivityTaskSection extends StatelessWidget {
  const ActivityTaskSection({
    required this.activityId,
    required this.tasks,
    required this.onAddTask,
    super.key,
  });

  final String activityId;
  final List<ActivityTask> tasks;
  final VoidCallback onAddTask;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                AppStrings.activityTaskHistoryTitle,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppPalette.ink,
                ),
              ),
            ),
            SizedBox(
              height: 38,
              child: FilledButton.icon(
                onPressed: onAddTask,
                style: FilledButton.styleFrom(
                  backgroundColor: AppPalette.accent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                icon: const Icon(Icons.add_rounded, size: 17),
                label: const Text(AppStrings.activityAddTask),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (tasks.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppPalette.cardBorder),
            ),
            child: const Text(
              AppStrings.activityTaskEmpty,
              style: TextStyle(fontSize: 12.5, color: AppPalette.muted),
            ),
          )
        else
          ActivityTaskTable(activityId: activityId, tasks: tasks),
      ],
    );
  }
}

/// Fixed-width data table so all columns stay readable on a phone.
///
/// The table is wider than the screen and scrolls horizontally, matching the
/// "Daftar riwayat task" mock.
class ActivityTaskTable extends ConsumerWidget {
  const ActivityTaskTable({
    required this.activityId,
    required this.tasks,
    super.key,
  });

  final String activityId;
  final List<ActivityTask> tasks;

  static const double _idWidth = 92;
  static const double _dateWidth = 92;
  static const double _titleWidth = 220;
  static const double _statusWidth = 96;
  static const double _actionWidth = 128;
  static const double _tableWidth =
      _idWidth +
      _dateWidth +
      _dateWidth +
      _titleWidth +
      _statusWidth +
      _actionWidth +
      20; // horizontal padding shared by the header and every row.

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppPalette.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: _tableWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                color: AppPalette.field,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 11,
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _HeaderCell(
                      width: _idWidth,
                      label: AppStrings.activityTaskTableId,
                    ),
                    _HeaderCell(
                      width: _dateWidth,
                      label: AppStrings.activityTaskTableStart,
                    ),
                    _HeaderCell(
                      width: _dateWidth,
                      label: AppStrings.activityTaskTableEnd,
                    ),
                    _HeaderCell(
                      width: _titleWidth,
                      label: AppStrings.activityTaskTableTitle,
                    ),
                    _HeaderCell(
                      width: _statusWidth,
                      label: AppStrings.activityTaskTableStatus,
                    ),
                    _HeaderCell(
                      width: _actionWidth,
                      label: AppStrings.activityTaskTableAction,
                      horizontalPadding: 8,
                    ),
                  ],
                ),
              ),
              for (var index = 0; index < tasks.length; index++)
                _TaskTableRow(
                  task: tasks[index],
                  showDivider: index < tasks.length - 1,
                  onDetail: () => context.push(
                    Routes.activityTaskDetailPath(activityId, tasks[index].id),
                    extra: tasks[index],
                  ),
                  onComplete: () => _complete(context, ref, tasks[index]),
                  onCancel: () => _cancel(context, ref, tasks[index]),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _complete(
    BuildContext context,
    WidgetRef ref,
    ActivityTask task,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(AppStrings.activityTaskCompleteConfirmTitle),
        content: const Text(AppStrings.activityTaskCompleteConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(AppStrings.activityTaskCompleteAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await ref.read(activityRepositoryProvider).completeTask(task.id);
      ref.invalidate(activityDetailProvider(activityId));
      ref.invalidate(activityListProvider);
      if (context.mounted) {
        _showMessage(context, AppStrings.activityTaskCompleteSuccess);
      }
    } on Object catch (error) {
      if (context.mounted) _showMessage(context, failureMessage(error));
    }
  }

  Future<void> _cancel(
    BuildContext context,
    WidgetRef ref,
    ActivityTask task,
  ) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _CancelTaskDialog(),
    );
    if (reason == null || !context.mounted) return;

    try {
      await ref
          .read(activityRepositoryProvider)
          .cancelTask(task.id, reason: reason);
      ref.invalidate(activityDetailProvider(activityId));
      ref.invalidate(activityListProvider);
      if (context.mounted) {
        _showMessage(context, AppStrings.activityTaskCancelSuccess);
      }
    } on Object catch (error) {
      if (context.mounted) _showMessage(context, failureMessage(error));
    }
  }

  static void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _HeaderCell extends StatelessWidget {
  const _HeaderCell({
    required this.width,
    required this.label,
    this.horizontalPadding = 0,
  });

  final double width;
  final String label;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        child: Text(
          label,
          maxLines: 2,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            height: 1.3,
            color: AppPalette.muted,
          ),
        ),
      ),
    );
  }
}

class _TaskTableRow extends StatelessWidget {
  const _TaskTableRow({
    required this.task,
    required this.showDivider,
    required this.onDetail,
    required this.onComplete,
    required this.onCancel,
  });

  final ActivityTask task;
  final bool showDivider;
  final VoidCallback onDetail;
  final VoidCallback onComplete;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: showDivider
            ? const Border(bottom: BorderSide(color: AppPalette.cardBorder))
            : null,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: ActivityTaskTable._idWidth,
            child: _BodyText(
              task.id.isEmpty ? '-' : task.id,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(
            width: ActivityTaskTable._dateWidth,
            child: _BodyText(_date(task.created)),
          ),
          SizedBox(
            width: ActivityTaskTable._dateWidth,
            child: _BodyText(_date(task.plannedDueDate)),
          ),
          SizedBox(
            width: ActivityTaskTable._titleWidth,
            child: _BodyText(
              task.title.trim().isEmpty
                  ? AppStrings.activityTaskUntitled
                  : task.title,
              fontWeight: FontWeight.w500,
              height: 1.45,
            ),
          ),
          SizedBox(
            width: ActivityTaskTable._statusWidth,
            child: Align(
              alignment: Alignment.centerLeft,
              child: ActivityTaskStatusPill(status: task.status),
            ),
          ),
          SizedBox(
            width: ActivityTaskTable._actionWidth,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ActivityActionTile(
                    icon: Icons.visibility_outlined,
                    color: AppPalette.accent,
                    background: AppPalette.infoSurface,
                    tooltip: AppStrings.seeDetail,
                    onTap: onDetail,
                  ),
                  if (task.canChangeStatus) ...[
                    ActivityActionTile(
                      icon: Icons.close_rounded,
                      color: AppPalette.danger,
                      background: AppPalette.dangerSurface,
                      tooltip: AppStrings.activityTaskCancelAction,
                      onTap: onCancel,
                    ),
                    ActivityActionTile(
                      icon: Icons.check_rounded,
                      color: AppPalette.success,
                      background: AppPalette.successSurface,
                      tooltip: AppStrings.activityTaskCompleteAction,
                      onTap: onComplete,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BodyText extends StatelessWidget {
  const _BodyText(
    this.text, {
    this.fontWeight = FontWeight.w600,
    this.height = 1.35,
  });

  final String text;
  final FontWeight fontWeight;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 11.5,
        fontWeight: fontWeight,
        height: height,
        color: AppPalette.ink,
      ),
    );
  }
}

class _CancelTaskDialog extends StatefulWidget {
  const _CancelTaskDialog();

  @override
  State<_CancelTaskDialog> createState() => _CancelTaskDialogState();
}

class _CancelTaskDialogState extends State<_CancelTaskDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(AppStrings.activityTaskCancelConfirmTitle),
      content: TextField(
        controller: _controller,
        autofocus: true,
        minLines: 2,
        maxLines: 4,
        decoration: const InputDecoration(
          hintText: AppStrings.activityTaskCancelReasonHint,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text(AppStrings.activityTaskCancelAction),
        ),
      ],
    );
  }
}

String _date(DateTime? value) =>
    value == null ? '-' : AppStrings.formatDate(value);
