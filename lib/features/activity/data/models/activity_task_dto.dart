import '../../../../core/network/api_date.dart';
import '../../domain/entities/activity_task.dart';

String? _string(Object? value) {
  if (value is String) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
  return null;
}

List<String> _strings(Object? value) {
  if (value is! List) return const [];
  return List.unmodifiable(
    value
        .whereType<String>()
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty),
  );
}

/// One row of `/api/activity/{activityId}/tasks`.
class ActivityTaskDto {
  const ActivityTaskDto({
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

  factory ActivityTaskDto.fromJson(Map<String, dynamic> json) {
    return ActivityTaskDto(
      id: _string(json['id']) ?? '',
      swapActivityId: _string(json['swapActivityId']) ?? '',
      adUserId: _string(json['adUserId']) ?? '',
      creatorName: _string(json['creatorName']) ?? '',
      title: _string(json['taskTitle']) ?? '',
      description: _string(json['description']) ?? '',
      status: activityTaskStatusFrom(json['status']),
      plannedDueDate: parseApiDate(json['plannedDueDate']),
      actualCompletedDate: parseApiDate(json['actualCompletedDate']),
      attachments: _string(json['attachments']) ?? '',
      attachmentUrls: _strings(json['attachmentUrls']),
      cancellationReason: _string(json['cancellationReason']) ?? '',
      created: parseApiDate(json['created']),
      updated: parseApiDate(json['updated']),
    );
  }

  ActivityTask toEntity() {
    return ActivityTask(
      id: id,
      swapActivityId: swapActivityId,
      adUserId: adUserId,
      creatorName: creatorName,
      title: title,
      description: description,
      status: status,
      plannedDueDate: plannedDueDate,
      actualCompletedDate: actualCompletedDate,
      attachments: attachments,
      attachmentUrls: attachmentUrls,
      cancellationReason: cancellationReason,
      created: created,
      updated: updated,
    );
  }
}
