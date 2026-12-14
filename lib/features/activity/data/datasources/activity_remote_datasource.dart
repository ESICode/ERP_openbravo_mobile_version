import 'package:dio/dio.dart';
import 'package:logging/logging.dart';

import '../../../../core/error/error_mapper.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/logging/app_log.dart';
import '../../../../core/network/api_envelope.dart';
import '../../../../core/network/endpoints/activity_endpoints.dart';
import '../../../../core/network/endpoints/file_endpoints.dart';
import '../../domain/entities/activity.dart';
import '../../domain/entities/activity_attachment.dart';
import '../models/activity_dto.dart';
import '../models/activity_task_dto.dart';

/// Activity endpoints served by the middleware.
///
/// These controllers return bare Spring objects (`Page`, DTO, list) instead of
/// the usual `{status, data}` envelope, so every response is accepted in both
/// shapes.
class ActivityRemoteDataSource {
  ActivityRemoteDataSource({required Dio dio}) : _dio = dio;

  final Dio _dio;
  final Logger _log = AppLog.of('activity-api');

  Future<List<ActivityDto>> activities() async {
    // `/api/activity/my` returns the signed-in user's activities as one list
    // (not a Spring page), so no pagination loop is needed. Month/status
    // filtering happens locally in the controller.
    final payload = await _get(ActivityEndpoints.mine);
    return _rows(payload).map(ActivityDto.fromJson).toList(growable: false);
  }

  Future<ActivityDto> detail(String id) async {
    final payload = await _get(ActivityEndpoints.detail(id));
    final row = _item(payload);
    if (row == null) throw const NotFoundFailure(AppStrings.activityNotFound);
    return ActivityDto.fromJson(row);
  }

  /// The full employee directory for the assignee picker.
  ///
  /// `/api/activity/assignees` has no search parameter, so the caller filters
  /// the returned rows locally.
  Future<List<ActivityEmployeeDto>> searchAssignees() async {
    final payload = await _get(ActivityEndpoints.assignees);
    return _rows(payload)
        .map(ActivityEmployeeDto.fromJson)
        .toList(growable: false);
  }

  /// Tasks that belong to one activity.
  Future<List<ActivityTaskDto>> tasks(String activityId) async {
    final payload = await _get(ActivityEndpoints.tasks(activityId));
    return _rows(payload).map(ActivityTaskDto.fromJson).toList(growable: false);
  }

  /// Creates a task under one activity.
  Future<ActivityTaskDto> createTask({
    required String activityId,
    required String title,
    required String description,
    required DateTime plannedDueDate,
    List<String> attachmentNames = const [],
  }) async {
    final payload = await _post(
      ActivityEndpoints.createTask(activityId),
      data: {
        'taskTitle': title.trim(),
        'description': description.trim(),
        'plannedDueDate': _apiDate(plannedDueDate),
        if (attachmentNames.isNotEmpty) 'attachmentList': attachmentNames,
      },
    );
    final row = _item(payload);
    if (row == null) {
      throw const ServerFailure(AppStrings.activityTaskCreateFailed);
    }
    return ActivityTaskDto.fromJson(row);
  }

  /// Uploads picked task attachments and returns the server file names.
  Future<List<String>> uploadAttachments(
    List<ActivityAttachment> attachments,
  ) async {
    if (attachments.isEmpty) {
      throw const ServerFailure(AppStrings.activityAttachmentPickFailed);
    }

    final single = attachments.length == 1;
    final form = FormData();
    for (final attachment in attachments) {
      final bytes = attachment.bytes;
      if (bytes == null || bytes.isEmpty) {
        throw const ServerFailure(AppStrings.activityAttachmentPickFailed);
      }
      form.files.add(
        MapEntry(
          single ? 'file' : 'files',
          MultipartFile.fromBytes(
            bytes,
            filename: attachment.name,
            contentType: DioMediaType.parse(attachment.mimeType),
          ),
        ),
      );
    }

    final payload = await _post(
      single ? FileEndpoints.upload : FileEndpoints.uploadMultiple,
      data: form,
    );
    final names = _fileNames(payload);
    if (names.isEmpty) {
      throw const ServerFailure(AppStrings.activityTaskCreateFailed);
    }
    return names;
  }

  /// Marks one task as completed.
  Future<ActivityTaskDto> completeTask(String taskId) async {
    final payload = await _post(ActivityEndpoints.completeTask(taskId));
    final row = _item(payload);
    if (row == null) throw const ServerFailure(AppStrings.unknown);
    return ActivityTaskDto.fromJson(row);
  }

  /// Cancels one task with an optional reason.
  Future<ActivityTaskDto> cancelTask(
    String taskId, {
    String reason = '',
  }) async {
    final payload = await _post(
      ActivityEndpoints.cancelTask(taskId),
      data: {if (reason.trim().isNotEmpty) 'cancellationReason': reason.trim()},
    );
    final row = _item(payload);
    if (row == null) throw const ServerFailure(AppStrings.unknown);
    return ActivityTaskDto.fromJson(row);
  }

  /// Adds employees to the activity assignment.
  Future<ActivityDto> assign(String activityId, List<String> userIds) async {
    final payload = await _post(
      ActivityEndpoints.assign(activityId),
      data: {'assignedUserIds': userIds},
    );
    final row = _item(payload);
    if (row == null) throw const ServerFailure(AppStrings.unknown);
    return ActivityDto.fromJson(row);
  }

  /// Removes one employee from the activity assignment.
  Future<ActivityDto> unassign(String activityId, String userId) async {
    final payload = await _delete(
      ActivityEndpoints.unassign(activityId, userId),
    );
    final row = _item(payload);
    if (row == null) throw const ServerFailure(AppStrings.unknown);
    return ActivityDto.fromJson(row);
  }

  Future<ActivityDto> create({
    required String title,
    required String description,
    required DateTime startDate,
    required DateTime targetDueDate,
    required ActivityPriority priority,
    List<String> assignedEmployeeIds = const [],
  }) async {
    final payload = await _post(
      ActivityEndpoints.create,
      data: {
        'activityTitle': title.trim(),
        'description': description.trim(),
        'startDate': _apiDate(startDate),
        'targetDueDate': _apiDate(targetDueDate),
        'priority': priority.apiValue,
        'assignedUserIds': assignedEmployeeIds,
      },
    );
    final row = _item(payload);
    if (row == null) throw const ServerFailure(AppStrings.activityCreateFailed);
    return ActivityDto.fromJson(row);
  }

  Future<ActivityDto> complete(String id) async {
    final payload = await _post(ActivityEndpoints.complete(id));
    final row = _item(payload);
    if (row == null) throw const ServerFailure(AppStrings.unknown);
    return ActivityDto.fromJson(row);
  }

  Future<ActivityDto> cancel(String id, {required String reason}) async {
    final payload = await _post(
      ActivityEndpoints.cancel(id),
      data: {'cancellationReason': reason.trim()},
    );
    final row = _item(payload);
    if (row == null) throw const ServerFailure(AppStrings.unknown);
    return ActivityDto.fromJson(row);
  }

  Future<Object?> _get(String path, {Map<String, dynamic>? query}) async {
    try {
      final response = await _dio.get<Object?>(path, queryParameters: query);
      return _unwrap(response.data);
    } on DioException catch (error) {
      throw _mapError(error);
    }
  }

  Future<Object?> _post(String path, {Object? data}) async {
    try {
      final response = await _dio.post<Object?>(path, data: data);
      return _unwrap(response.data);
    } on DioException catch (error) {
      throw _mapError(error);
    }
  }

  Future<Object?> _delete(String path) async {
    try {
      final response = await _dio.delete<Object?>(path);
      return _unwrap(response.data);
    } on DioException catch (error) {
      throw _mapError(error);
    }
  }

  Object? _unwrap(Object? body) {
    final envelope = ApiEnvelope.fromBody(body);
    if (envelope == null) return body;
    if (!envelope.isSuccess) {
      throw ServerFailure(envelope.message ?? AppStrings.unknown);
    }
    return envelope.data;
  }

  Map<String, dynamic>? _map(Object? value) {
    if (value is Map) return value.cast<String, dynamic>();
    return null;
  }

  List<Map<String, dynamic>> _rows(Object? payload) {
    var value = payload;
    final map = _map(value);
    if (map != null) {
      final content = map['content'];
      if (content is List) {
        value = content;
      } else if (map['data'] is List) {
        value = map['data'];
      } else if (map['data'] is Map) {
        value = map['data'];
      }
    }
    if (value is List) {
      return value
          .whereType<Map>()
          .map((row) => row.cast<String, dynamic>())
          .toList(growable: false);
    }
    return const [];
  }

  Map<String, dynamic>? _item(Object? payload) {
    final map = _map(payload);
    if (map != null) {
      final data = map['data'];
      if (data is Map) return data.cast<String, dynamic>();
      return map;
    }
    final rows = _rows(payload);
    return rows.length == 1 ? rows.first : null;
  }

  List<String> _fileNames(Object? payload) {
    final map = _map(payload);
    if (map == null) return const [];

    var names = _strings(map['fileNames']);
    if (names.isEmpty) {
      final single = map['fileName'];
      if (single is String && single.trim().isNotEmpty) {
        names = [single.trim()];
      }
    }
    if (names.isEmpty) {
      final raw = map['attachments'];
      if (raw is String) {
        names = raw
            .split(',')
            .map((name) => name.trim())
            .where((name) => name.isNotEmpty)
            .toList(growable: false);
      }
    }
    if (names.isEmpty) {
      final files = map['files'];
      if (files is List) {
        names = files
            .whereType<Map>()
            .map((row) => row['fileName'])
            .whereType<String>()
            .map((name) => name.trim())
            .where((name) => name.isNotEmpty)
            .toList(growable: false);
      }
    }
    return List.unmodifiable(names);
  }

  static List<String> _strings(Object? value) {
    if (value is! List) return const [];
    return value
        .whereType<String>()
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }

  static String _apiDate(DateTime value) {
    final date =
        '${value.year.toString().padLeft(4, '0')}-'
        '${value.month.toString().padLeft(2, '0')}-'
        '${value.day.toString().padLeft(2, '0')}';
    return date;
  }

  Failure _mapError(DioException error) {
    final status = error.response?.statusCode;
    if (status == 401 || status == 403) {
      return const UnauthorizedFailure();
    }
    final envelope = ApiEnvelope.fromBody(error.response?.data);
    final message = envelope?.message;
    if (message != null && message.isNotEmpty) {
      return ServerFailure(message, statusCode: status, cause: error);
    }
    _log.fine('activity request failed: $error');
    return mapDioException(error);
  }
}
