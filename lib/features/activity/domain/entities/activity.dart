import '../../../../core/l10n/app_strings.dart';
import 'activity_employee.dart';
import 'activity_task.dart';

/// Lifecycle of an activity (`status` on `/api/activity/my`).
enum ActivityStatus { inProgress, completed, cancelled }

/// Priority shown on the activity card and chosen in the create form.
enum ActivityPriority { high, medium, low }

extension ActivityStatusX on ActivityStatus {
  String get label => switch (this) {
    ActivityStatus.inProgress => AppStrings.activityStatusInProgress,
    ActivityStatus.completed => AppStrings.activityStatusCompleted,
    ActivityStatus.cancelled => AppStrings.activityStatusCancelled,
  };

  String get apiValue => switch (this) {
    ActivityStatus.inProgress => 'IN_PROGRESS',
    ActivityStatus.completed => 'COMPLETED',
    ActivityStatus.cancelled => 'CANCELLED',
  };
}

extension ActivityPriorityX on ActivityPriority {
  String get label => switch (this) {
    ActivityPriority.high => AppStrings.activityPriorityHigh,
    ActivityPriority.medium => AppStrings.activityPriorityMedium,
    ActivityPriority.low => AppStrings.activityPriorityLow,
  };

  String get apiValue => switch (this) {
    ActivityPriority.high => 'HIGH',
    ActivityPriority.medium => 'MEDIUM',
    ActivityPriority.low => 'LOW',
  };
}

/// One activity returned by `GET /api/activity/my`.
class Activity {
  const Activity({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    required this.priority,
    required this.startDate,
    required this.targetDueDate,
    this.picId = '',
    this.picName = '',
    this.actualCompletedDate,
    this.created,
    this.assignedEmployeeIds = const [],
    this.assignees = const [],
    this.tasks = const [],
    this.totalTasks = 0,
    this.completedTasks = 0,
    this.documentNumber = '',
    this.isCreator = false,
  });

  final String id;

  /// Human-readable document number (`value` on the API). Kept separate from
  /// [id] because detail/task/assignment endpoints still use [id].
  final String documentNumber;

  final String title;
  final String description;
  final ActivityStatus status;
  final ActivityPriority priority;
  final DateTime startDate;
  final DateTime targetDueDate;
  final DateTime? actualCompletedDate;

  /// Creation timestamp from the API, shown as "Dibuat pada …".
  final DateTime? created;

  final String picId;
  final String picName;
  final List<String> assignedEmployeeIds;

  /// Full assignee records from the activity detail response.
  final List<ActivityEmployee> assignees;

  /// Tasks nested in the activity detail response. The detail page still
  /// prefers `GET /api/activity/{id}/tasks` and uses this as a fallback.
  final List<ActivityTask> tasks;

  final int totalTasks;
  final int completedTasks;

  /// Whether the signed-in user created the activity.
  ///
  /// Only the creator may add or remove assignees.
  final bool isCreator;

  /// What the UI shows as “ID aktivitas”.
  ///
  /// Prefers the API `value`; falls back to [id] for older responses.
  String get displayId => documentNumber.trim().isEmpty ? id : documentNumber;

  bool get isCompleted => status == ActivityStatus.completed;
  bool get isCancelled => status == ActivityStatus.cancelled;

  /// Percentage shown by the card progress bar.
  ///
  /// Completed documents are 100%, cancelled documents 0%. While in progress
  /// the task ratio wins when the backend reports tasks; otherwise elapsed time
  /// between the start and target dates is used.
  int get progressPercent {
    if (isCompleted) return 100;
    if (isCancelled) return 0;
    if (totalTasks > 0) {
      return ((completedTasks / totalTasks) * 100).clamp(0, 100).round();
    }

    final now = DateUtilsLike.today;
    final start = DateUtilsLike.dateOnly(startDate);
    final target = DateUtilsLike.dateOnly(targetDueDate);
    if (!target.isAfter(start)) {
      return now.isBefore(start) ? 0 : 100;
    }
    if (now.isBefore(start)) return 0;
    if (now.isAfter(target)) return 100;
    final total = target.difference(start).inDays;
    final elapsed = now.difference(start).inDays;
    if (total <= 0) return 100;
    return ((elapsed / total) * 100).clamp(0, 100).round();
  }

  /// True when the activity is still running after its target date.
  bool get isOverdue {
    if (status != ActivityStatus.inProgress) return false;
    final now = DateUtilsLike.today;
    return DateUtilsLike.dateOnly(targetDueDate).isBefore(now);
  }
}

/// Small date helper so the entity stays free of Flutter imports.
abstract final class DateUtilsLike {
  static DateTime get today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  static DateTime dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}
