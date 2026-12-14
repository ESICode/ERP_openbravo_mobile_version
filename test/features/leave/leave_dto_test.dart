import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/l10n/app_strings.dart';
import 'package:hr_app/features/leave/data/models/leave_dto.dart';
import 'package:hr_app/features/leave/domain/entities/leave_request.dart';

Map<String, dynamic> _leave({
  String id = 'leave-1',
  String status = 'WA',
  String? title,
  String? reason = 'Keperluan keluarga',
  List<String>? attachmentUrls,
  String? attachments,
}) {
  return {
    'id': id,
    'title': ?title,
    'startDate': '2026-10-28',
    'endDate': '2026-10-29',
    'totalDays': 2,
    'reason': reason,
    'status': status,
    'created': '2026-10-26 08:40:00',
    'value': 'CUTI-2026-0001',
    'delegateUserName': 'Budi Santoso',
    'attachmentUrls': ?attachmentUrls,
    'attachments': ?attachments,
  };
}

void main() {
  group('status mapping', () {
    test('maps the document codes', () {
      expect(leaveStatusFrom('WA'), LeaveStatus.pending);
      expect(leaveStatusFrom('AP'), LeaveStatus.approved);
      expect(leaveStatusFrom('RJ'), LeaveStatus.rejected);
      expect(leaveStatusFrom('CANCELLED'), LeaveStatus.cancelled);
      expect(leaveStatusFrom('approved'), LeaveStatus.approved);
      expect(leaveStatusFrom(null), LeaveStatus.pending);
    });
  });

  group('LeaveDto', () {
    test('parses the middleware payload', () {
      final dto = LeaveDto.fromJson(_leave());

      expect(dto.id, 'leave-1');
      expect(dto.documentNo, 'CUTI-2026-0001');
      expect(dto.startDate, DateTime(2026, 10, 28));
      expect(dto.endDate, DateTime(2026, 10, 29));
      expect(dto.totalDays, 2);
      expect(dto.reason, 'Keperluan keluarga');
      expect(dto.status, LeaveStatus.pending);
      expect(dto.created, DateTime(2026, 10, 26, 8, 40));
      expect(dto.delegateName, 'Budi Santoso');
      expect(dto.title, '');
      expect(dto.displayTitle, 'Keperluan keluarga');
    });

    test('prefers the API leave type over the reason', () {
      final dto = LeaveDto.fromJson(_leave(title: 'Cuti tahunan'));

      expect(dto.title, 'Cuti tahunan');
      expect(dto.displayTitle, 'Cuti tahunan');
      expect(dto.toEntity().title, 'Cuti tahunan');
    });

    test('falls back to Cuti when the reason is empty', () {
      final dto = LeaveDto.fromJson(_leave(reason: '  '));

      expect(dto.reason, '');
      expect(dto.displayTitle, AppStrings.leaveFallbackTitle);
    });

    test('builds attachments from public URLs', () {
      final dto = LeaveDto.fromJson(
        _leave(
          attachmentUrls: [
            'http://192.168.242.47:8081/api/files/Surat_Dokter.pdf',
            'http://192.168.242.47:8081/api/files/foto.png',
          ],
        ),
      );

      expect(dto.attachments, hasLength(2));
      expect(dto.attachments.first.name, 'Surat_Dokter.pdf');
      expect(dto.attachments.first.mimeType, 'application/pdf');
      expect(dto.attachments.first.url, contains('/api/files/'));
      expect(dto.attachments.last.isPdf, isFalse);
      expect(dto.attachments.last.mimeType, 'image/png');
    });

    test('builds attachments from a comma separated list', () {
      final dto = LeaveDto.fromJson(
        _leave(attachments: 'Surat_Dokter.pdf, foto.jpeg'),
      );

      expect(dto.attachments.map((item) => item.name), [
        'Surat_Dokter.pdf',
        'foto.jpeg',
      ]);
      expect(dto.attachments.first.url, contains('/api/files/'));
    });

    test('converts to the detail entity', () {
      final request = LeaveDto.fromJson(
        _leave(attachmentUrls: ['/api/files/Surat_Dokter.pdf']),
      ).toEntity();

      expect(request.id, 'leave-1');
      expect(request.title, 'Keperluan keluarga');
      expect(request.submittedAt, DateTime(2026, 10, 26, 8, 40));
      expect(request.hasDelegation, isTrue);
      expect(request.delegation, 'Budi Santoso');
      expect(request.allAttachments, hasLength(1));
      expect(request.approvals, isEmpty);
    });
  });

  group('LeaveApprovalDto', () {
    test('reads the approver name from the notes prefix', () {
      final approved = LeaveApprovalDto.fromJson({
        'id': 'h1',
        'stepLevel': 1,
        'action': 'APPROVED',
        'notes': 'Disetujui oleh Budi Santoso',
        'actionAt': '2026-10-27 10:15:00',
      });

      expect(approved.status, LeaveStatus.approved);
      expect(approved.approverName, 'Budi Santoso');
      expect(approved.toEntity().decidedAt, DateTime(2026, 10, 27, 10, 15));
      expect(approved.toEntity().historyId, 'h1');
      expect(approved.toEntity().stepLevel, 1);
    });

    test('keeps a pending step undated', () {
      final pending = LeaveApprovalDto.fromJson({
        'id': 'h2',
        'stepLevel': 2,
        'action': 'PENDING',
        'notes': 'Menunggu persetujuan Siti Aminah',
        'actionAt': '2026-10-26 08:40:00',
      });

      expect(pending.status, LeaveStatus.pending);
      expect(pending.approverName, 'Siti Aminah');
      expect(pending.toEntity().decidedAt, isNull);
    });

    test('falls back when the notes do not carry a name', () {
      final row = LeaveApprovalDto.fromJson({
        'id': 'h3',
        'stepLevel': 1,
        'action': 'REJECTED',
        'notes': 'Berkas tidak lengkap',
        'actionAt': '2026-10-27 09:00:00',
      });

      expect(row.approverName, AppStrings.leaveApproverFallback);
    });
  });

  group('PendingLeaveApprovalDto', () {
    test('parses the approver queue row', () {
      final dto = PendingLeaveApprovalDto.fromJson({
        'historyId': 'h1',
        'documentId': 'leave-1',
        'documentNo': 'CUTI-2026-0001',
        'requesterName': 'Jovi',
        'title': 'Cuti tahunan',
        'startDate': '2026-10-28',
        'endDate': '2026-10-29',
        'totalDays': 2,
        'reason': 'Keperluan keluarga',
        'submittedAt': '2026-10-26 08:40:00',
        'stepLevel': 1,
        'delegateUserName': 'Budi Santoso',
        'attachmentUrls': ['/api/files/Surat_Dokter.pdf'],
      });

      final entity = dto.toEntity();
      expect(entity.historyId, 'h1');
      expect(entity.documentId, 'leave-1');
      expect(entity.documentNo, 'CUTI-2026-0001');
      expect(entity.requesterName, 'Jovi');
      expect(entity.title, 'Cuti tahunan');
      expect(entity.displayTitle, 'Cuti tahunan');
      expect(entity.totalDays, 2);
      expect(entity.stepLevel, 1);
      expect(entity.delegateName, 'Budi Santoso');
      expect(entity.submittedAt, DateTime(2026, 10, 26, 8, 40));
      expect(entity.attachments, hasLength(1));
    });

    test('uses a fallback requester name', () {
      final dto = PendingLeaveApprovalDto.fromJson({
        'historyId': 'h1',
        'documentId': 'leave-1',
      });

      expect(dto.requesterName, AppStrings.leaveRequesterFallback);
      expect(dto.title, '');
      expect(dto.toEntity().displayTitle, '');
      expect(dto.totalDays, 0);
    });
  });

  group('ApprovalResultDto', () {
    test('maps the decision response', () {
      final result = ApprovalResultDto.fromJson({
        'historyId': 'h1',
        'action': 'APPROVED',
        'stepLevel': 1,
        'documentStatus': 'AP',
        'message': 'Pengajuan disetujui.',
        'finalStep': true,
      }).toEntity();

      expect(result.action, 'APPROVED');
      expect(result.documentStatus, LeaveStatus.approved);
      expect(result.message, 'Pengajuan disetujui.');
      expect(result.finalStep, isTrue);
    });

    test('uses the envelope message when the payload has none', () {
      final result = ApprovalResultDto.fromJson({
        'historyId': 'h1',
        'action': 'REJECTED',
        'documentStatus': 'RJ',
        'finalStep': false,
      }, envelopeMessage: 'Pengajuan ditolak oleh atasan.').toEntity();

      expect(result.message, 'Pengajuan ditolak oleh atasan.');
      expect(result.documentStatus, LeaveStatus.rejected);
    });
  });

  group('LeaveDelegateDto', () {
    test('prefers fullName and falls back to name', () {
      final full = LeaveDelegateDto.fromJson({
        'adUserId': 'D1',
        'fullName': 'Budi Santoso',
        'name': 'Budi',
      });
      final simple = LeaveDelegateDto.fromJson({
        'adUserId': 'D2',
        'name': 'Siti Aminah',
      });

      expect(full.toEntity().id, 'D1');
      expect(full.toEntity().name, 'Budi Santoso');
      expect(simple.toEntity().name, 'Siti Aminah');
    });
  });

  group('UploadedFilesDto', () {
    test('reads the comma separated attachments field', () {
      final dto = UploadedFilesDto.fromJson({
        'attachments': 'att_1.pdf, att_2.jpg',
        'fileUrls': ['http://api.test/api/files/att_1.pdf'],
      });

      expect(dto.fileNames, ['att_1.pdf', 'att_2.jpg']);
      expect(dto.urls, hasLength(1));
    });

    test('falls back to fileNames and files[].fileName', () {
      final fromNames = UploadedFilesDto.fromJson({
        'fileNames': ['att_1.pdf'],
      });
      final fromFiles = UploadedFilesDto.fromJson({
        'files': [
          {'fileName': 'att_2.pdf'},
          {'fileName': 'att_3.jpg'},
        ],
      });

      expect(fromNames.fileNames, ['att_1.pdf']);
      expect(fromFiles.fileNames, ['att_2.pdf', 'att_3.jpg']);
    });
  });

  group('formatApiDateTime', () {
    test('pads the date and fixes the time at midnight', () {
      expect(formatApiDateTime(DateTime(2026, 1, 5)), '2026-01-05 00:00:00');
      expect(formatApiDateTime(DateTime(2026, 11, 20)), '2026-11-20 00:00:00');
    });
  });
}
