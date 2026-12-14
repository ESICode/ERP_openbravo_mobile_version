import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/error/error_mapper.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/month_year_field.dart';
import '../../../../core/widgets/month_year_picker.dart';
import '../../activity_providers.dart';
import '../../domain/entities/activity.dart';
import '../../domain/entities/activity_attachment.dart';
import '../../domain/entities/activity_employee.dart';

/// Status options in the activity filter.
enum ActivityStatusFilter { all, inProgress, completed, cancelled }

extension ActivityStatusFilterX on ActivityStatusFilter {
  ActivityStatus? get status => switch (this) {
    ActivityStatusFilter.all => null,
    ActivityStatusFilter.inProgress => ActivityStatus.inProgress,
    ActivityStatusFilter.completed => ActivityStatus.completed,
    ActivityStatusFilter.cancelled => ActivityStatus.cancelled,
  };

  String get label => switch (this) {
    ActivityStatusFilter.all => AppStrings.activityStatusAll,
    ActivityStatusFilter.inProgress => AppStrings.activityStatusInProgress,
    ActivityStatusFilter.completed => AppStrings.activityStatusCompleted,
    ActivityStatusFilter.cancelled => AppStrings.activityStatusCancelled,
  };
}

extension ActivityStatusStyleX on ActivityStatus {
  Color get background => switch (this) {
    ActivityStatus.inProgress => const Color(0xFFFFF4E4),
    ActivityStatus.completed => AppPalette.successSurface,
    ActivityStatus.cancelled => const Color(0xFFF1F5F9),
  };

  Color get foreground => switch (this) {
    ActivityStatus.inProgress => const Color(0xFFD98A1F),
    ActivityStatus.completed => AppPalette.success,
    ActivityStatus.cancelled => AppPalette.muted,
  };

  Color get accent => switch (this) {
    ActivityStatus.inProgress => AppPalette.accent,
    ActivityStatus.completed => AppPalette.success,
    ActivityStatus.cancelled => AppPalette.danger,
  };
}

extension ActivityPriorityStyleX on ActivityPriority {
  Color get foreground => switch (this) {
    ActivityPriority.high => AppPalette.priorityHigh,
    ActivityPriority.medium => AppPalette.priorityMedium,
    ActivityPriority.low => AppPalette.success,
  };

  Color get background => switch (this) {
    ActivityPriority.high => AppPalette.priorityHighSurface,
    ActivityPriority.medium => AppPalette.priorityMediumSurface,
    ActivityPriority.low => AppPalette.successSurface,
  };
}

/// Colored priority badge used on the activity detail and list card.
class ActivityPriorityPill extends StatelessWidget {
  const ActivityPriorityPill({required this.priority, super.key});

  final ActivityPriority priority;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: priority.background,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        priority.label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: priority.foreground,
        ),
      ),
    );
  }
}

/// Status and month dropdowns above the activity list.
class ActivityFilterBar extends StatelessWidget {
  const ActivityFilterBar({
    required this.status,
    required this.month,
    required this.onStatusChanged,
    required this.onMonthChanged,
    super.key,
  });

  final ActivityStatusFilter status;
  final DateTime month;
  final ValueChanged<ActivityStatusFilter> onStatusChanged;
  final ValueChanged<DateTime> onMonthChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: _FilterColumn(
            label: AppStrings.activityStatusFilter,
            child: _FilterMenu<ActivityStatusFilter>(
              value: status,
              display: status.label,
              items: [
                for (final filter in ActivityStatusFilter.values)
                  (filter, filter.label),
              ],
              onSelected: onStatusChanged,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 5,
          child: _FilterColumn(
            label: AppStrings.activityMonthFilter,
            child: MonthYearField(
              month: month,
              onTap: () async {
                final picked = await showMonthYearPicker(
                  context: context,
                  initial: month,
                );
                if (picked != null) onMonthChanged(picked);
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _FilterColumn extends StatelessWidget {
  const _FilterColumn({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: AppPalette.faint,
          ),
        ),
        const SizedBox(height: 7),
        child,
      ],
    );
  }
}

class _FilterMenu<T> extends StatelessWidget {
  const _FilterMenu({
    required this.value,
    required this.display,
    required this.items,
    required this.onSelected,
  });

  final T value;
  final String display;
  final List<(T, String)> items;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<T>(
      initialValue: value,
      onSelected: onSelected,
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      itemBuilder: (context) => [
        for (final item in items)
          PopupMenuItem<T>(value: item.$1, child: Text(item.$2)),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppPalette.fieldBorder),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                display,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppPalette.ink,
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: AppPalette.muted,
            ),
          ],
        ),
      ),
    );
  }
}

/// One activity row in the history list.
///
/// The card shows the document id, the title, the creation date and the action
/// tiles. Complete/cancel are only offered to the creator while the activity is
/// still running; the backend enforces the same rule.
class ActivityCard extends ConsumerWidget {
  const ActivityCard({required this.activity, required this.onTap, super.key});

  final Activity activity;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final created = activity.created ?? activity.startDate;
    final canManage =
        activity.isCreator && activity.status == ActivityStatus.inProgress;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.cardBorder),
        boxShadow: AppPalette.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 3,
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: activity.status.accent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (activity.displayId.isNotEmpty) ...[
                                Text(
                                  activity.displayId,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w500,
                                    color: AppPalette.faint,
                                  ),
                                ),
                                const SizedBox(height: 4),
                              ],
                              Text(
                                activity.title.trim().isEmpty
                                    ? AppStrings.activity
                                    : activity.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  height: 1.3,
                                  color: AppPalette.ink,
                                ),
                              ),
                              const SizedBox(height: 7),
                              ActivityPriorityPill(priority: activity.priority),
                              const SizedBox(height: 8),
                              Text(
                                AppStrings.activityCreatedAt(created),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w500,
                                  color: AppPalette.faint,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 66,
                          child: Wrap(
                            alignment: WrapAlignment.end,
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              ActivityActionTile(
                                icon: Icons.visibility_outlined,
                                color: AppPalette.accent,
                                background: AppPalette.infoSurface,
                                tooltip: AppStrings.seeDetail,
                                onTap: onTap,
                              ),
                              if (canManage) ...[
                                ActivityActionTile(
                                  icon: Icons.check_rounded,
                                  color: AppPalette.success,
                                  background: AppPalette.successSurface,
                                  tooltip: AppStrings.activityCompleteAction,
                                  onTap: () => _complete(context, ref),
                                ),
                                ActivityActionTile(
                                  icon: Icons.delete_outline_rounded,
                                  color: AppPalette.danger,
                                  background: AppPalette.dangerSurface,
                                  tooltip: AppStrings.activityCancelAction,
                                  onTap: () => _cancel(context, ref),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _complete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(AppStrings.activityCompleteConfirmTitle),
        content: const Text(AppStrings.activityCompleteConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(AppStrings.activityCompleteAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await ref.read(activityRepositoryProvider).complete(activity.id);
      ref.invalidate(activityListProvider);
      if (context.mounted) {
        _showMessage(context, AppStrings.activityCompleteSuccess);
      }
    } on Object catch (error) {
      if (context.mounted) _showMessage(context, failureMessage(error));
    }
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _CancelActivityDialog(),
    );
    if (reason == null || !context.mounted) return;

    try {
      await ref
          .read(activityRepositoryProvider)
          .cancel(activity.id, reason: reason);
      ref.invalidate(activityListProvider);
      if (context.mounted) {
        _showMessage(context, AppStrings.activityCancelSuccess);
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

/// Small rounded icon button used by the activity card and task table.
class ActivityActionTile extends StatelessWidget {
  const ActivityActionTile({
    required this.icon,
    required this.color,
    required this.background,
    required this.tooltip,
    required this.onTap,
    super.key,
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

class _CancelActivityDialog extends StatefulWidget {
  const _CancelActivityDialog();

  @override
  State<_CancelActivityDialog> createState() => _CancelActivityDialogState();
}

class _CancelActivityDialogState extends State<_CancelActivityDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(AppStrings.activityCancelConfirmTitle),
      content: TextField(
        controller: _controller,
        autofocus: true,
        minLines: 2,
        maxLines: 4,
        decoration: const InputDecoration(
          hintText: AppStrings.activityCancelReasonHint,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text(AppStrings.activityCancelAction),
        ),
      ],
    );
  }
}

/// Read-only boxed field used for the auto-generated document ids.
class ActivityReadOnlyField extends StatelessWidget {
  const ActivityReadOnlyField({
    required this.label,
    required this.value,
    super.key,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FormLabel(label: label),
        const SizedBox(height: 10),
        Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: AppPalette.field,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppPalette.fieldBorder),
          ),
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
      ],
    );
  }
}

/// Three-way segmented priority control used by the activity form.
class ActivityPrioritySelector extends StatelessWidget {
  const ActivityPrioritySelector({
    required this.value,
    required this.onChanged,
    super.key,
  });

  final ActivityPriority value;
  final ValueChanged<ActivityPriority> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _FormLabel(label: AppStrings.activityPriorityLabel),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 0; i < ActivityPriority.values.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(
                child: _PriorityOption(
                  priority: ActivityPriority.values[i],
                  selected: value == ActivityPriority.values[i],
                  onTap: () => onChanged(ActivityPriority.values[i]),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _PriorityOption extends StatelessWidget {
  const _PriorityOption({
    required this.priority,
    required this.selected,
    required this.onTap,
  });

  final ActivityPriority priority;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? priority.background : Colors.white,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? priority.foreground : AppPalette.fieldBorder,
            ),
          ),
          child: Text(
            priority.label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? priority.foreground : AppPalette.muted,
            ),
          ),
        ),
      ),
    );
  }
}

/// Bordered single-line input used by the activity form.
class ActivityTextField extends StatelessWidget {
  const ActivityTextField({
    required this.label,
    required this.controller,
    required this.hint,
    this.hasError = false,
    this.onChanged,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final String hint;
  final bool hasError;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FormLabel(label: label),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: hasError ? AppPalette.danger : AppPalette.fieldBorder,
            ),
          ),
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
              color: AppPalette.ink,
            ),
            decoration: InputDecoration(
              isDense: true,
              hintText: hint,
              hintStyle: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
                color: AppPalette.muted,
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 15),
            ),
          ),
        ),
        if (hasError) const _FieldError(),
      ],
    );
  }
}

class ActivityTextArea extends StatelessWidget {
  const ActivityTextArea({
    required this.label,
    required this.controller,
    required this.hint,
    this.onChanged,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FormLabel(label: label),
        const SizedBox(height: 10),
        Container(
          height: 112,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppPalette.fieldBorder),
          ),
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            expands: true,
            maxLines: null,
            minLines: null,
            textAlignVertical: TextAlignVertical.top,
            style: const TextStyle(
              color: AppPalette.ink,
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
              height: 1.45,
            ),
            decoration: InputDecoration(
              isDense: true,
              hintText: hint,
              hintStyle: const TextStyle(
                color: AppPalette.muted,
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
                height: 1.45,
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),
      ],
    );
  }
}

class _FormLabel extends StatelessWidget {
  const _FormLabel({required this.label, this.suffix});

  final String label;
  final String? suffix;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppPalette.muted,
          ),
        ),
        if (suffix != null) ...[
          const SizedBox(width: 6),
          Text(
            suffix!,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppPalette.faint,
            ),
          ),
        ],
      ],
    );
  }
}

class _FieldError extends StatelessWidget {
  const _FieldError();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: 5),
      child: Text(
        AppStrings.notFilled,
        style: TextStyle(
          color: AppPalette.danger,
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

/// Searchable employee picker with chips.
///
/// Nothing is fetched until the user types. After a 500 ms pause the field
/// searches the assignee directory (cached in SQLite by the repository) and
/// filters the returned rows by the live query.
class ActivityAssigneeField extends ConsumerStatefulWidget {
  const ActivityAssigneeField({
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final List<ActivityEmployee> selected;
  final ValueChanged<List<ActivityEmployee>> onChanged;

  @override
  ConsumerState<ActivityAssigneeField> createState() =>
      _ActivityAssigneeFieldState();
}

class _ActivityAssigneeFieldState extends ConsumerState<ActivityAssigneeField> {
  static const Duration _debounce = Duration(milliseconds: 500);

  final _controller = TextEditingController();
  final _focus = FocusNode();
  Timer? _timer;
  String _query = '';
  String _debouncedQuery = '';

  @override
  void dispose() {
    _timer?.cancel();
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _timer?.cancel();
    final query = value.trim();
    setState(() => _query = value);
    if (query.isEmpty) {
      setState(() => _debouncedQuery = '');
      return;
    }
    _timer = Timer(_debounce, () {
      if (!mounted) return;
      setState(() => _debouncedQuery = query);
    });
  }

  void _add(ActivityEmployee employee) {
    if (widget.selected.any((item) => item.id == employee.id)) return;
    widget.onChanged([...widget.selected, employee]);
    _controller.clear();
    _timer?.cancel();
    setState(() {
      _query = '';
      _debouncedQuery = '';
    });
    _focus.requestFocus();
  }

  void _remove(ActivityEmployee employee) {
    widget.onChanged([
      for (final item in widget.selected)
        if (item.id != employee.id) item,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final search = ref.watch(activityAssigneeSearchProvider(_debouncedQuery));
    final selectedIds = {for (final item in widget.selected) item.id};
    final liveQuery = _query.trim().toLowerCase();
    final matches = (search.value ?? const <ActivityEmployee>[])
        .where((employee) => !selectedIds.contains(employee.id))
        .where((employee) {
          if (liveQuery.isEmpty) return true;
          return employee.displayName.toLowerCase().contains(liveQuery) ||
              employee.employeeNumber.toLowerCase().contains(liveQuery) ||
              employee.username.toLowerCase().contains(liveQuery) ||
              employee.email.toLowerCase().contains(liveQuery);
        })
        .take(6)
        .toList(growable: false);

    final hasQuery = _query.trim().isNotEmpty;
    final debouncing = hasQuery && _debouncedQuery != _query.trim();
    final loading = hasQuery && (debouncing || search.isLoading);
    final failed = hasQuery && !loading && search.hasError;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _FormLabel(
          label: AppStrings.activityAssigneesLabel,
          suffix: AppStrings.leaveOptional,
        ),
        const SizedBox(height: 10),
        if (widget.selected.isNotEmpty) ...[
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              for (final employee in widget.selected)
                InputChip(
                  label: Text(employee.displayName),
                  labelStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppPalette.accent,
                  ),
                  backgroundColor: AppPalette.infoSurface,
                  side: BorderSide.none,
                  deleteIcon: const Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: AppPalette.accent,
                  ),
                  onDeleted: () => _remove(employee),
                  deleteButtonTooltipMessage: AppStrings.activityRemoveAssignee,
                ),
            ],
          ),
          const SizedBox(height: 9),
        ],
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppPalette.fieldBorder),
          ),
          child: TextField(
            controller: _controller,
            focusNode: _focus,
            onChanged: _onChanged,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
              color: AppPalette.ink,
            ),
            decoration: InputDecoration(
              isDense: true,
              hintText: AppStrings.activityAssigneesHint,
              hintStyle: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
                color: AppPalette.muted,
              ),
              prefixIcon: const Icon(
                Icons.person_outline_rounded,
                size: 19,
                color: AppPalette.faint,
              ),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 32,
                minHeight: 20,
              ),
              suffixIcon: loading
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : null,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 15),
            ),
          ),
        ),
        if (failed)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              AppStrings.activityAssigneesLoadFailed,
              style: TextStyle(fontSize: 11, color: AppPalette.danger),
            ),
          )
        else if (hasQuery && !loading && matches.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              AppStrings.activityAssigneesEmpty,
              style: TextStyle(fontSize: 11, color: AppPalette.faint),
            ),
          )
        else if (hasQuery && matches.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppPalette.cardBorder),
              boxShadow: AppPalette.softShadow,
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final employee in matches)
                  Material(
                    color: Colors.transparent,
                    child: ListTile(
                      dense: true,
                      visualDensity: VisualDensity.compact,
                      title: Text(
                        employee.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppPalette.ink,
                        ),
                      ),
                      subtitle: employee.subtitle.isEmpty
                          ? null
                          : Text(
                              employee.subtitle,
                              style: const TextStyle(
                                fontSize: 10.5,
                                color: AppPalette.faint,
                              ),
                            ),
                      onTap: () => _add(employee),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Upload area for the optional task attachment.
class ActivityAttachmentField extends StatelessWidget {
  const ActivityAttachmentField({
    required this.attachments,
    required this.onPick,
    required this.onRemove,
    super.key,
  });

  final List<ActivityAttachment> attachments;
  final VoidCallback onPick;
  final ValueChanged<ActivityAttachment> onRemove;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final attachment in attachments) ...[
          _SelectedAttachment(
            attachment: attachment,
            onRemove: () => onRemove(attachment),
          ),
          const SizedBox(height: 10),
        ],
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: onPick,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppPalette.fieldBorder),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.cloud_download_rounded,
                    size: 38,
                    color: AppPalette.faint,
                  ),
                  SizedBox(height: 8),
                  Text(
                    AppStrings.activityTaskAttachmentPick,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppPalette.muted,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    AppStrings.activityTaskAttachmentTypes,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      color: AppPalette.faint,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SelectedAttachment extends StatelessWidget {
  const _SelectedAttachment({required this.attachment, required this.onRemove});

  final ActivityAttachment attachment;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final isPdf = attachment.isPdf;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppPalette.fieldBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isPdf ? AppPalette.dangerSurface : AppPalette.infoSurface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isPdf ? Icons.picture_as_pdf_rounded : Icons.image_outlined,
              size: 22,
              color: isPdf ? AppPalette.danger : AppPalette.accent,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              attachment.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: 1.35,
                color: AppPalette.ink,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 40,
            height: 40,
            child: Material(
              color: AppPalette.field,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: onRemove,
                customBorder: const CircleBorder(),
                child: const Center(
                  child: Icon(
                    Icons.close_rounded,
                    size: 20,
                    color: AppPalette.muted,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
