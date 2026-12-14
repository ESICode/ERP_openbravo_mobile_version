import '../../../../core/l10n/app_strings.dart';
import '../../../../core/network/api_date.dart';
import '../../../../core/network/endpoints/file_endpoints.dart';
import '../../domain/entities/leave_delegate.dart';
import '../../domain/entities/leave_request.dart';
import '../../domain/entities/pending_leave_approval.dart';

// Re-exported so existing imports of this file keep seeing the date helpers.
export '../../../../core/network/api_date.dart';

String? _string(Object? value) {
  if (value is String) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
  return null;
}

double _double(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}

List<String> _strings(Object? value) {
  if (value is List) {
    return value
        .whereType<String>()
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }
  return const [];
}

/// Maps the API status codes to the UI enum. `CANCELLED` only appears on an
/// approval step after a rejection, never on the document itself.
LeaveStatus leaveStatusFrom(Object? value) {
  switch (_string(value)?.toUpperCase()) {
    case 'AP':
    case 'APPROVED':
      return LeaveStatus.approved;
    case 'RJ':
    case 'REJECTED':
      return LeaveStatus.rejected;
    case 'CANCELLED':
      return LeaveStatus.cancelled;
    default:
      return LeaveStatus.pending;
  }
}

const Map<String, String> _mimeByExtension = {
  'png': 'image/png',
  'jpg': 'image/jpeg',
  'jpeg': 'image/jpeg',
  'webp': 'image/webp',
  'gif': 'image/gif',
  'pdf': 'application/pdf',
  'doc': 'application/msword',
  'docx':
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
};

String _mimeFor(String name) {
  final dot = name.lastIndexOf('.');
  if (dot < 0 || dot == name.length - 1) return 'application/octet-stream';
  return _mimeByExtension[name.substring(dot + 1).toLowerCase()] ??
      'application/octet-stream';
}

LeaveAttachment _attachmentFromUrl(String url) {
  final segments = Uri.tryParse(url)?.pathSegments;
  final name = segments != null && segments.isNotEmpty ? segments.last : url;
  return LeaveAttachment(
    name: name,
    mimeType: _mimeFor(name),
    sizeBytes: 0,
    url: url,
  );
}

List<LeaveAttachment> _attachmentsFrom(Map<String, dynamic> json) {
  final urls = _strings(json['attachmentUrls']);
  if (urls.isNotEmpty) {
    return urls.map(_attachmentFromUrl).toList(growable: false);
  }
  final raw = _string(json['attachments']);
  if (raw == null) return const [];
  return raw
      .split(',')
      .map((name) => name.trim())
      .where((name) => name.isNotEmpty)
      .map(
        (name) => LeaveAttachment(
          name: name,
          mimeType: _mimeFor(name),
          sizeBytes: 0,
          // The upload response only gives names; the middleware serves each
          // one from `GET /api/files/{fileName}`, resolved by the leave client.
          url: FileEndpoints.download(name),
        ),
      )
      .toList(growable: false);
}

/// One leave document (`/api/leave/my`, `/api/leave/{id}`).
class LeaveDto {
  const LeaveDto({
    required this.id,
    required this.startDate,
    required this.endDate,
    required this.totalDays,
    required this.reason,
    required this.status,
    required this.created,
    required this.attachments,
    this.title = '',
    this.documentNo = '',
    this.delegateName,
    this.ownerId = '',
  });

  final String id;
  final String title;
  final DateTime startDate;
  final DateTime endDate;
  final int totalDays;
  final String reason;
  final LeaveStatus status;
  final DateTime created;
  final List<LeaveAttachment> attachments;
  final String documentNo;
  final String? delegateName;
  final String ownerId;

  factory LeaveDto.fromJson(Map<String, dynamic> json) {
    final start = parseApiDate(json['startDate']) ?? DateTime.now();
    final end = parseApiDate(json['endDate']) ?? start;
    return LeaveDto(
      id: _string(json['id']) ?? '',
      title: _string(json['title']) ?? '',
      startDate: start,
      endDate: end,
      totalDays: _double(json['totalDays']).round(),
      reason: _string(json['reason']) ?? '',
      status: leaveStatusFrom(json['status']),
      created: parseApiDate(json['created']) ?? start,
      attachments: _attachmentsFrom(json),
      documentNo: _string(json['value']) ?? '',
      delegateName: _string(json['delegateUserName']),
      ownerId: _string(json['adUserId']) ?? '',
    );
  }

  /// The leave type (`title`) is the card heading; older middleware that did
  /// not send it falls back to the reason, then to a generic label.
  String get displayTitle {
    if (title.isNotEmpty) return title;
    if (reason.isNotEmpty) return reason;
    return AppStrings.leaveFallbackTitle;
  }

  LeaveRequest toEntity() {
    return LeaveRequest(
      id: id,
      title: displayTitle,
      status: status,
      submittedAt: created,
      startDate: startDate,
      endDate: endDate,
      totalDays: totalDays,
      reason: reason,
      delegation: delegateName,
      attachments: attachments,
      ownerId: ownerId,
    );
  }
}

/// One step of `/api/leave/{id}/approval-history`, or of
/// `/api/approval/history`.
class LeaveApprovalDto {
  const LeaveApprovalDto({
    required this.id,
    required this.stepLevel,
    required this.action,
    required this.notes,
    required this.actionAt,
    this.documentId,
  });

  final String id;
  final int stepLevel;
  final String action;
  final String? notes;
  final DateTime? actionAt;
  final String? documentId;

  factory LeaveApprovalDto.fromJson(Map<String, dynamic> json) {
    return LeaveApprovalDto(
      id: _string(json['id']) ?? '',
      stepLevel: _double(json['stepLevel']).round(),
      action: _string(json['action']) ?? '',
      notes: _string(json['notes']),
      actionAt: parseApiDate(json['actionAt']),
      documentId: _string(json['swapLeaveRequestId']),
    );
  }

  LeaveStatus get status => leaveStatusFrom(action);

  /// The API sends an approver id, not a name. The backend writes the name into
  /// `notes` ("Disetujui oleh …"), so that is the only source for the UI.
  String get approverName {
    final text = notes;
    if (text == null) return AppStrings.leaveApproverFallback;
    for (final prefix in const [
      'Disetujui oleh ',
      'Ditolak oleh ',
      'Menunggu persetujuan ',
    ]) {
      if (text.startsWith(prefix) && text.length > prefix.length) {
        return text.substring(prefix.length).trim();
      }
    }
    return AppStrings.leaveApproverFallback;
  }

  LeaveApproval toEntity() {
    return LeaveApproval(
      approverName: approverName,
      status: status,
      // A pending step carries the creation timestamp, not a decision.
      decidedAt: status == LeaveStatus.pending ? null : actionAt,
      note: notes,
      stepLevel: stepLevel,
      historyId: id,
      documentId: documentId,
    );
  }
}

/// One row of `/api/approval/pending/leave`.
class PendingLeaveApprovalDto {
  const PendingLeaveApprovalDto({
    required this.historyId,
    required this.documentId,
    required this.documentNo,
    required this.requesterName,
    required this.startDate,
    required this.endDate,
    required this.totalDays,
    required this.submittedAt,
    required this.stepLevel,
    required this.reason,
    required this.attachments,
    this.title = '',
    this.delegateName,
  });

  final String historyId;
  final String documentId;
  final String documentNo;
  final String requesterName;
  final String title;
  final DateTime startDate;
  final DateTime endDate;
  final int totalDays;
  final DateTime submittedAt;
  final int stepLevel;
  final String reason;
  final List<LeaveAttachment> attachments;
  final String? delegateName;

  factory PendingLeaveApprovalDto.fromJson(Map<String, dynamic> json) {
    final start = parseApiDate(json['startDate']) ?? DateTime.now();
    return PendingLeaveApprovalDto(
      historyId: _string(json['historyId']) ?? '',
      documentId: _string(json['documentId']) ?? '',
      documentNo: _string(json['documentNo']) ?? '',
      requesterName:
          _string(json['requesterName']) ?? AppStrings.leaveRequesterFallback,
      title: _string(json['title']) ?? '',
      startDate: start,
      endDate: parseApiDate(json['endDate']) ?? start,
      totalDays: _double(json['totalDays']).round(),
      submittedAt: parseApiDate(json['submittedAt']) ?? start,
      stepLevel: _double(json['stepLevel']).round(),
      reason: _string(json['reason']) ?? '',
      attachments: _attachmentsFrom(json),
      delegateName: _string(json['delegateUserName']),
    );
  }

  PendingLeaveApproval toEntity() {
    return PendingLeaveApproval(
      historyId: historyId,
      documentId: documentId,
      requesterName: requesterName,
      title: title,
      startDate: startDate,
      endDate: endDate,
      totalDays: totalDays,
      submittedAt: submittedAt,
      stepLevel: stepLevel,
      documentNo: documentNo,
      reason: reason,
      delegateName: delegateName,
      attachments: attachments,
    );
  }
}

/// Result of `POST /api/approval/{historyId}/approve|reject`.
class ApprovalResultDto {
  const ApprovalResultDto({
    required this.historyId,
    required this.action,
    required this.documentStatus,
    required this.message,
    required this.finalStep,
    required this.stepLevel,
  });

  final String historyId;
  final String action;
  final LeaveStatus documentStatus;
  final String message;
  final bool finalStep;
  final int stepLevel;

  factory ApprovalResultDto.fromJson(
    Map<String, dynamic> json, {
    String envelopeMessage = '',
  }) {
    final nested = _string(json['message'])?.trim() ?? '';
    final envelope = envelopeMessage.trim();
    return ApprovalResultDto(
      historyId: _string(json['historyId']) ?? '',
      action: _string(json['action']) ?? '',
      documentStatus: leaveStatusFrom(json['documentStatus']),
      message: nested.isNotEmpty ? nested : envelope,
      finalStep: json['finalStep'] == true,
      stepLevel: _double(json['stepLevel']).round(),
    );
  }

  ApprovalResult toEntity() {
    return ApprovalResult(
      historyId: historyId,
      action: action,
      documentStatus: documentStatus,
      message: message,
      finalStep: finalStep,
      stepLevel: stepLevel,
    );
  }
}

/// One row of `GET /api/leave/delegates`.
class LeaveDelegateDto {
  const LeaveDelegateDto({required this.adUserId, required this.name});

  final String adUserId;
  final String name;

  factory LeaveDelegateDto.fromJson(Map<String, dynamic> json) {
    return LeaveDelegateDto(
      adUserId: _string(json['adUserId']) ?? '',
      name: _string(json['fullName']) ?? _string(json['name']) ?? '',
    );
  }

  LeaveDelegate toEntity() => LeaveDelegate(id: adUserId, name: name);
}

/// Result of `POST /api/files/upload` and `POST /api/files/upload-multiple`.
///
/// `attachments` is the comma separated string the submit endpoint expects;
/// `fileNames` and `files[].fileName` are accepted as fallbacks because the
/// middleware has returned all three shapes.
class UploadedFilesDto {
  const UploadedFilesDto({required this.fileNames, required this.urls});

  final List<String> fileNames;
  final List<String> urls;

  factory UploadedFilesDto.fromJson(Map<String, dynamic> json) {
    var names = _strings(json['fileNames']);
    if (names.isEmpty) {
      // `POST /api/files/upload` answers with a single `fileName`.
      final single = _string(json['fileName']);
      if (single != null) names = [single];
    }
    if (names.isEmpty) {
      final raw = _string(json['attachments']);
      if (raw != null) {
        names = raw
            .split(',')
            .map((name) => name.trim())
            .where((name) => name.isNotEmpty)
            .toList(growable: false);
      }
    }
    if (names.isEmpty) {
      final files = json['files'];
      if (files is List) {
        names = files
            .whereType<Map>()
            .map((row) => _string(row['fileName']))
            .whereType<String>()
            .toList(growable: false);
      }
    }
    return UploadedFilesDto(fileNames: names, urls: _strings(json['fileUrls']));
  }
}
