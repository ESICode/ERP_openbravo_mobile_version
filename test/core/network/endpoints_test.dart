import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/config/api_facade.dart';
import 'package:hr_app/core/network/endpoints/activity_endpoints.dart';
import 'package:hr_app/core/network/endpoints/announcement_endpoints.dart';
import 'package:hr_app/core/network/endpoints/approval_endpoints.dart';
import 'package:hr_app/core/network/endpoints/attendance_endpoints.dart';
import 'package:hr_app/core/network/endpoints/auth_endpoints.dart';
import 'package:hr_app/core/network/endpoints/erp_endpoints.dart';
import 'package:hr_app/core/network/endpoints/file_endpoints.dart';
import 'package:hr_app/core/network/endpoints/leave_endpoints.dart';
import 'package:hr_app/core/network/endpoints/overtime_endpoints.dart';
import 'package:hr_app/core/network/endpoints/profile_endpoints.dart';

/// Asserts that [url] is [path] resolved against [base] through the facade.
void _expectResolved(String base, String url, String path) {
  expect(url, ApiFacade.resolve(base, path));

  if (base.isEmpty) {
    expect(url, path);
    expect(Uri.parse(url).path, path);
    return;
  }

  // A base may carry its own path prefix (the ERP lives under `/btv`).
  final basePath = Uri.parse(base).path;
  expect(Uri.parse(url).path, '$basePath$path');
}

void main() {
  test('a configured host is prefixed to the path', () {
    expect(
      ApiFacade.resolve('http://10.0.0.2:8081', '/api/announcements/42'),
      'http://10.0.0.2:8081/api/announcements/42',
    );
  });

  test('an unconfigured build keeps the path relative', () {
    expect(
      ApiFacade.resolve('', '/api/announcements/42'),
      '/api/announcements/42',
    );
  });

  test('announcements are resolved by domain, not by a client base URL', () {
    _expectResolved(
      ApiFacade.apiBaseUrl,
      AnnouncementEndpoints.list,
      '/api/announcements',
    );
    _expectResolved(
      ApiFacade.apiBaseUrl,
      AnnouncementEndpoints.detail('42'),
      '/api/announcements/42',
    );
  });

  test('ids are encoded as one path segment', () {
    final uri = Uri.parse(AnnouncementEndpoints.detail('a/b c'));
    expect(uri.pathSegments, ['api', 'announcements', 'a/b c']);
  });

  test('auth and profile live on the API host', () {
    _expectResolved(
      ApiFacade.apiBaseUrl,
      AuthEndpoints.login,
      '/api/auth/login',
    );
    _expectResolved(
      ApiFacade.apiBaseUrl,
      AuthEndpoints.logout,
      '/api/auth/logout',
    );
    _expectResolved(
      ApiFacade.apiBaseUrl,
      ProfileEndpoints.me,
      '/api/profile/me',
    );
  });

  test('ERP endpoints live on the ERP host', () {
    _expectResolved(
      ApiFacade.erpBaseUrl,
      ErpEndpoints.adminUser,
      '/org.openbravo.service.json.jsonrest/ADUser',
    );
    _expectResolved(
      ApiFacade.erpBaseUrl,
      ErpEndpoints.formLogin,
      '/security/Login',
    );
  });

  test('leave, overtime and attendance endpoints stay under /api', () {
    _expectResolved(ApiFacade.apiBaseUrl, LeaveEndpoints.mine, '/api/leave/my');
    _expectResolved(
      ApiFacade.apiBaseUrl,
      LeaveEndpoints.delegates,
      '/api/leave/delegates',
    );
    _expectResolved(ApiFacade.apiBaseUrl, LeaveEndpoints.create, '/api/leave');
    _expectResolved(
      ApiFacade.apiBaseUrl,
      LeaveEndpoints.approvalHistory('l-1'),
      '/api/leave/l-1/approval-history',
    );
    _expectResolved(
      ApiFacade.apiBaseUrl,
      OvertimeEndpoints.mine,
      '/api/overtime/my',
    );
    _expectResolved(
      ApiFacade.apiBaseUrl,
      OvertimeEndpoints.detail('o-1'),
      '/api/overtime/o-1',
    );
    _expectResolved(
      ApiFacade.apiBaseUrl,
      AttendanceEndpoints.mine,
      '/api/attendance/manual/my',
    );
    _expectResolved(
      ApiFacade.apiBaseUrl,
      AttendanceEndpoints.today,
      '/api/attendance/today',
    );
    _expectResolved(
      ApiFacade.apiBaseUrl,
      AttendanceEndpoints.approvalHistory('att-1'),
      '/api/attendance/manual/att-1/approval-history',
    );
  });

  test('activity endpoints keep their nested paths', () {
    _expectResolved(
      ApiFacade.apiBaseUrl,
      ActivityEndpoints.mine,
      '/api/activity/my',
    );
    _expectResolved(
      ApiFacade.apiBaseUrl,
      ActivityEndpoints.tasks('a-1'),
      '/api/activity/a-1/tasks',
    );
    _expectResolved(
      ApiFacade.apiBaseUrl,
      ActivityEndpoints.unassign('a-1', 'u 1'),
      '/api/activity/a-1/assign/u%201',
    );
  });

  test('approval decisions and queues are explicit', () {
    _expectResolved(
      ApiFacade.apiBaseUrl,
      ApprovalEndpoints.pendingLeave,
      '/api/approval/pending/leave',
    );
    _expectResolved(
      ApiFacade.apiBaseUrl,
      ApprovalEndpoints.approve('h-1'),
      '/api/approval/h-1/approve',
    );
    _expectResolved(
      ApiFacade.apiBaseUrl,
      ApprovalEndpoints.reject('h-1'),
      '/api/approval/h-1/reject',
    );
    _expectResolved(
      ApiFacade.apiBaseUrl,
      ApprovalEndpoints.history,
      '/api/approval/history',
    );
  });

  test('file downloads rebuild the path from the file name', () {
    _expectResolved(
      ApiFacade.apiBaseUrl,
      FileEndpoints.download('uploads/att 1.pdf'),
      '/api/files/att%201.pdf',
    );
    _expectResolved(
      ApiFacade.apiBaseUrl,
      FileEndpoints.upload,
      '/api/files/upload',
    );
    _expectResolved(
      ApiFacade.apiBaseUrl,
      FileEndpoints.uploadMultiple,
      '/api/files/upload-multiple',
    );
  });
}
