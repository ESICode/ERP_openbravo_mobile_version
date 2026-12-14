import '../../../../core/l10n/app_strings.dart';

/// Lifecycle of one activity task (`status` on `/api/activity/{id}/tasks`).
enum ActivityTaskStatus { pending, inProgress, completed, cancelled }

extension ActivityTaskStatusX on ActivityTaskStatus {
  String get label => switch (this) {
    ActivityTaskStatus.pending => AppStrings.activityTaskStatusPending,
    ActivityTaskStatus.inProgress => AppStrings.activityTaskStatusInProgress,
    ActivityTaskStatus.completed => AppStrings.activityTaskStatusCompleted,
    ActivityTaskStatus.cancelled => AppStrings.activityTaskStatusCancelled,
  };

  String get apiValue => switch (this) {
    ActivityTaskStatus.pending => 'PENDING',
    ActivityTaskStatus.inProgress => 'IN_PROGRESS',
    ActivityTaskStatus.completed => 'COMPLETED',
    ActivityTaskStatus.cancelled => 'CANCELLED',
  };
}

ActivityTaskStatus activityTaskStatusFrom(Object? value) {
  switch (value is String ? value.trim().toUpperCase() : null) {
    case 'PENDING':
      return ActivityTaskStatus.pending;
    case 'COMPLETED':
      return ActivityTaskStatus.completed;
    case 'CANCELLED':
      return ActivityTaskStatus.cancelled;
    case 'IN_PROGRESS':
    default:
      return ActivityTaskStatus.inProgress;
  }
}

/// One task returned by `GET /api/activity/{activityId}/tasks` and nested in
/// `GET /api/activity/{id}`.
class ActivityTask {
  const ActivityTask({
    required this.id,
    required this.title,
    required this.status,
    this.swapActivityId = '',
    this.adUserId = '',
    this.creatorName = '',
    this.description = '',
    this.plannedDueDate,
    this.actualCompletedDate,
    this.attachments = '',
    this.attachmentUrls = const [],
    this.cancellationReason = '',
    this.created,
    this.updated,
  });

  final String id;
  final String swapActivityId;
  final String adUserId;
  final String creatorName;
  final String title;
  final String description;
  final ActivityTaskStatus status;
  final DateTime? plannedDueDate;
  final DateTime? actualCompletedDate;
  final String attachments;
  final List<String> attachmentUrls;
  final String cancellationReason;
  final DateTime? created;
  final DateTime? updated;

  bool get isCompleted => status == ActivityTaskStatus.completed;
  bool get isCancelled => status == ActivityTaskStatus.cancelled;
  bool get canChangeStatus => !isCompleted && !isCancelled;

  /// Attachment names from the comma-separated `attachments` field and the
  /// `attachmentUrls` list, without duplicates.
  List<String> get attachmentNames {
    final names = <String>[];

    void add(String value) {
      final name = value.trim();
      if (name.isEmpty || names.contains(name)) return;
      names.add(name);
    }

    for (final part in attachments.split(',')) {
      add(part);
    }
    for (final value in attachmentUrls) {
      final trimmed = value.trim();
      if (trimmed.isEmpty) continue;
      final uri = Uri.tryParse(trimmed);
      final segment = uri != null && uri.pathSegments.isNotEmpty
          ? uri.pathSegments.last
          : trimmed;
      try {
        add(Uri.decodeComponent(segment));
      } on Object {
        add(segment);
      }
    }
    return List.unmodifiable(names);
  }
}
