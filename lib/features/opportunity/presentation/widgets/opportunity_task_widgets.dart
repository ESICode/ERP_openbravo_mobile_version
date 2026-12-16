import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../domain/entities/opportunity_task.dart';
import '../../opportunity_providers.dart';

extension OpportunityTaskStatusStyleX on OpportunityTaskStatus {
  Color get background => switch (this) {
    OpportunityTaskStatus.planned => AppPalette.infoSurface,
    OpportunityTaskStatus.inProgress => const Color(0xFFFFF4E4),
    OpportunityTaskStatus.completed => AppPalette.successSurface,
  };

  Color get foreground => switch (this) {
    OpportunityTaskStatus.planned => AppPalette.accent,
    OpportunityTaskStatus.inProgress => const Color(0xFFD98A1F),
    OpportunityTaskStatus.completed => AppPalette.success,
  };
}

/// Status chip used in the task table.
class OpportunityTaskStatusPill extends StatelessWidget {
  const OpportunityTaskStatusPill({required this.status, super.key});

  final OpportunityTaskStatus status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: status.background,
        borderRadius: BorderRadius.circular(6),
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

/// Three-outlined-pill selector for the task type on the task form.
class OpportunityTaskTypeSelector extends StatelessWidget {
  const OpportunityTaskTypeSelector({
    required this.value,
    required this.onChanged,
    super.key,
  });

  final OpportunityTaskType value;
  final ValueChanged<OpportunityTaskType> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (
          var index = 0;
          index < OpportunityTaskType.values.length;
          index++
        ) ...[
          if (index > 0) const SizedBox(width: 10),
          Expanded(
            child: _TypeOption(
              type: OpportunityTaskType.values[index],
              selected: OpportunityTaskType.values[index] == value,
              onTap: () => onChanged(OpportunityTaskType.values[index]),
            ),
          ),
        ],
      ],
    );
  }
}

class _TypeOption extends StatelessWidget {
  const _TypeOption({
    required this.type,
    required this.selected,
    required this.onTap,
  });

  final OpportunityTaskType type;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppPalette.iconTile : Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? AppPalette.accent : AppPalette.fieldBorder,
            ),
          ),
          child: Text(
            type.label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? AppPalette.accent : AppPalette.muted,
            ),
          ),
        ),
      ),
    );
  }
}

/// The task list below the opportunity detail card: header with the add button
/// and a horizontally scrollable table.
class OpportunityTaskSection extends StatelessWidget {
  const OpportunityTaskSection({
    required this.opportunityId,
    required this.tasks,
    required this.onAddTask,
    super.key,
  });

  final String opportunityId;
  final List<OpportunityTask> tasks;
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
                AppStrings.opportunityTaskSectionTitle,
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
                label: const Text(AppStrings.opportunityTaskAdd),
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
              AppStrings.opportunityTaskEmpty,
              style: TextStyle(fontSize: 12.5, color: AppPalette.muted),
            ),
          )
        else
          OpportunityTaskTable(opportunityId: opportunityId, tasks: tasks),
      ],
    );
  }
}

/// Fixed-width data table matching the "Daftar riwayat task" mock.
class OpportunityTaskTable extends ConsumerWidget {
  const OpportunityTaskTable({
    required this.opportunityId,
    required this.tasks,
    super.key,
  });

  final String opportunityId;
  final List<OpportunityTask> tasks;

  static const double _titleWidth = 200;
  static const double _statusWidth = 92;
  static const double _typeWidth = 88;
  static const double _assigneeWidth = 120;
  static const double _dateWidth = 100;
  static const double _actionWidth = 128;
  static const double _tableWidth =
      _titleWidth +
      _statusWidth +
      _typeWidth +
      _assigneeWidth +
      _dateWidth +
      _dateWidth +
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
                      width: _titleWidth,
                      label: AppStrings.opportunityTaskTableTitle,
                    ),
                    _HeaderCell(
                      width: _statusWidth,
                      label: AppStrings.opportunityTaskTableStatus,
                    ),
                    _HeaderCell(
                      width: _typeWidth,
                      label: AppStrings.opportunityTaskTableType,
                    ),
                    _HeaderCell(
                      width: _assigneeWidth,
                      label: AppStrings.opportunityTaskTableAssignee,
                    ),
                    _HeaderCell(
                      width: _dateWidth,
                      label: AppStrings.opportunityTaskTableStart,
                    ),
                    _HeaderCell(
                      width: _dateWidth,
                      label: AppStrings.opportunityTaskTableEnd,
                    ),
                    _HeaderCell(
                      width: _actionWidth,
                      label: AppStrings.opportunityTaskTableAction,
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
                    Routes.opportunityTaskDetailPath(
                      opportunityId,
                      tasks[index].id,
                    ),
                    extra: tasks[index],
                  ),
                  onEdit: () => _edit(context, ref, tasks[index]),
                  onDelete: () => _delete(context, ref, tasks[index]),
                  onComplete: () => _complete(context, ref, tasks[index]),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    OpportunityTask task,
  ) async {
    final saved = await context.push<bool>(
      Routes.opportunityTaskEditPath(opportunityId, task.id),
      extra: task,
    );
    if (saved != true || !context.mounted) return;

    ref.invalidate(opportunityTasksProvider(opportunityId));
    _showMessage(context, AppStrings.opportunityTaskUpdated);
  }

  Future<void> _complete(
    BuildContext context,
    WidgetRef ref,
    OpportunityTask task,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(AppStrings.opportunityTaskCompleteConfirmTitle),
        content: const Text(AppStrings.opportunityTaskCompleteConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(AppStrings.opportunityTaskComplete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await ref
          .read(opportunityRepositoryProvider)
          .updateTask(task.copyWith(status: OpportunityTaskStatus.completed));
      ref.invalidate(opportunityTasksProvider(opportunityId));
      if (context.mounted) {
        _showMessage(context, AppStrings.opportunityTaskCompleted);
      }
    } on Object {
      if (context.mounted) {
        _showMessage(context, AppStrings.opportunityTaskActionFailed);
      }
    }
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    OpportunityTask task,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(AppStrings.opportunityTaskDeleteConfirmTitle),
        content: const Text(AppStrings.opportunityTaskDeleteConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(AppStrings.opportunityTaskDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await ref.read(opportunityRepositoryProvider).deleteTask(task.id);
      ref.invalidate(opportunityTasksProvider(opportunityId));
      if (context.mounted) {
        _showMessage(context, AppStrings.opportunityTaskDeleted);
      }
    } on Object {
      if (context.mounted) {
        _showMessage(context, AppStrings.opportunityTaskActionFailed);
      }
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
    required this.onEdit,
    required this.onDelete,
    required this.onComplete,
  });

  final OpportunityTask task;
  final bool showDivider;
  final VoidCallback onDetail;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onComplete;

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
            width: OpportunityTaskTable._titleWidth,
            child: _BodyText(
              task.title.trim().isEmpty
                  ? AppStrings.opportunityTaskTitleLabel
                  : task.title,
              fontWeight: FontWeight.w500,
              height: 1.45,
            ),
          ),
          SizedBox(
            width: OpportunityTaskTable._statusWidth,
            child: Align(
              alignment: Alignment.centerLeft,
              child: OpportunityTaskStatusPill(status: task.status),
            ),
          ),
          SizedBox(
            width: OpportunityTaskTable._typeWidth,
            child: _BodyText(task.type.label),
          ),
          SizedBox(
            width: OpportunityTaskTable._assigneeWidth,
            child: _BodyText(task.assignee, fontWeight: FontWeight.w500),
          ),
          SizedBox(
            width: OpportunityTaskTable._dateWidth,
            child: _BodyText(AppStrings.formatDate(task.startDate)),
          ),
          SizedBox(
            width: OpportunityTaskTable._dateWidth,
            child: _BodyText(AppStrings.formatDate(task.dueDate)),
          ),
          SizedBox(
            width: OpportunityTaskTable._actionWidth,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _ActionTile(
                    icon: Icons.visibility_outlined,
                    color: AppPalette.accent,
                    background: AppPalette.infoSurface,
                    tooltip: AppStrings.seeDetail,
                    onTap: onDetail,
                  ),
                  if (!task.isCompleted) ...[
                    _ActionTile(
                      icon: Icons.edit_outlined,
                      color: const Color(0xFF7C3AED),
                      background: const Color(0xFFF1E9FF),
                      tooltip: AppStrings.opportunityTaskEdit,
                      onTap: onEdit,
                    ),
                    _ActionTile(
                      icon: Icons.delete_outline_rounded,
                      color: AppPalette.danger,
                      background: AppPalette.dangerSurface,
                      tooltip: AppStrings.opportunityTaskDelete,
                      onTap: onDelete,
                    ),
                    _ActionTile(
                      icon: Icons.check_rounded,
                      color: AppPalette.success,
                      background: AppPalette.successSurface,
                      tooltip: AppStrings.opportunityTaskComplete,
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

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.color,
    required this.background,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: SizedBox.square(
        dimension: 30,
        child: Material(
          color: background,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(8),
            child: Icon(icon, size: 16, color: color),
          ),
        ),
      ),
    );
  }
}
