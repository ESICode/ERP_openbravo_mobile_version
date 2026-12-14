import '../../config/api_facade.dart';

/// Activity and task endpoints, rooted at the API host.
abstract final class ActivityEndpoints {
  static const String _root = '/api/activity';

  /// Activities the signed-in user created or was assigned to.
  static String get mine => ApiFacade.api('$_root/my');

  /// Submits a new activity.
  static String get create => ApiFacade.api(_root);

  /// Employee directory for the activity assignee picker.
  static String get assignees => ApiFacade.api('$_root/assignees');

  static String detail(Object id) =>
      ApiFacade.api('$_root/${ApiFacade.segment(id)}');

  /// Tasks that belong to one activity.
  static String tasks(Object activityId) =>
      ApiFacade.api('$_root/${ApiFacade.segment(activityId)}/tasks');

  /// Creates a task under one activity (`POST`).
  static String createTask(Object activityId) => tasks(activityId);

  static String complete(Object id) =>
      ApiFacade.api('$_root/${ApiFacade.segment(id)}/complete');

  static String cancel(Object id) =>
      ApiFacade.api('$_root/${ApiFacade.segment(id)}/cancel');

  /// Adds one or more employees to an activity's assignment.
  static String assign(Object activityId) =>
      ApiFacade.api('$_root/${ApiFacade.segment(activityId)}/assign');

  /// Removes one employee from an activity's assignment.
  static String unassign(Object activityId, Object userId) => ApiFacade.api(
    '$_root/${ApiFacade.segment(activityId)}/assign/${ApiFacade.segment(userId)}',
  );

  static String completeTask(Object taskId) =>
      ApiFacade.api('$_root/tasks/${ApiFacade.segment(taskId)}/complete');

  static String cancelTask(Object taskId) =>
      ApiFacade.api('$_root/tasks/${ApiFacade.segment(taskId)}/cancel');
}
