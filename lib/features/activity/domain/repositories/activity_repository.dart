import '../entities/activity.dart';
import '../entities/activity_attachment.dart';
import '../entities/activity_employee.dart';
import '../entities/activity_task.dart';

/// Activity data for the signed-in employee.
abstract interface class ActivityRepository {
  /// Every activity where the user is PIC or an assignee.
  Future<List<Activity>> activities();

  Future<Activity> detail(String id);

  /// Searches the assignee directory. Empty queries return no rows without
  /// touching the network.
  Future<List<ActivityEmployee>> searchAssignees(String query);

  /// Tasks that belong to one activity.
  Future<List<ActivityTask>> tasks(String activityId);

  /// Creates a task under [activityId].
  Future<ActivityTask> createTask({
    required String activityId,
    required String title,
    required String description,
    required DateTime plannedDueDate,
    List<String> attachmentNames = const [],
  });

  /// Uploads the picked task attachments and returns their server names.
  Future<List<String>> uploadAttachments(List<ActivityAttachment> attachments);

  /// Marks one task as completed.
  Future<ActivityTask> completeTask(String taskId);

  /// Cancels one task with an optional reason.
  Future<ActivityTask> cancelTask(String taskId, {String reason});

  /// Adds employees to the activity assignment.
  Future<Activity> assign(String activityId, List<String> userIds);

  /// Resolves employee records for the given ids using the assignee directory.
  Future<List<ActivityEmployee>> assigneesByIds(List<String> ids);

  /// Removes one employee from the activity assignment.
  Future<Activity> unassign(String activityId, String userId);

  Future<Activity> create({
    required String title,
    required String description,
    required DateTime startDate,
    required DateTime targetDueDate,
    required ActivityPriority priority,
    List<String> assignedEmployeeIds = const [],
  });

  /// Available for a later edit/status flow. The current UI is read-only.
  Future<Activity> complete(String id);

  /// Available for a later edit/status flow. The current UI is read-only.
  Future<Activity> cancel(String id, {required String reason});
}
