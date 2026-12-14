import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/error/failure.dart';
import 'package:hr_app/core/l10n/app_strings.dart';
import 'package:hr_app/features/leave/data/datasources/leave_remote_datasource.dart';
import 'package:hr_app/features/leave/data/repositories/leave_repository_impl.dart';
import 'package:hr_app/features/leave/domain/entities/leave_request.dart';

/// Answers every request from [handler] and records the options it saw.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);

  final ResponseBody Function(RequestOptions options) handler;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Object? body, {int status = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

Map<String, dynamic> _success(Object? data) => {
  'status': 'SUCCESS',
  'message': 'ok',
  'data': data,
  'timestamp': '2026-10-26T08:40:00',
};

/// Builds a repository over a Dio that answers with [handler].
({LeaveRepositoryImpl repository, _FakeAdapter adapter}) _build(
  ResponseBody Function(RequestOptions options) handler,
) {
  final adapter = _FakeAdapter(handler);
  final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
    ..httpClientAdapter = adapter;
  final remote = LeaveRemoteDataSource(dio: dio);
  return (repository: LeaveRepositoryImpl(remote: remote), adapter: adapter);
}

void main() {
  test('requests the month, year and status filters', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(
        _success([
          {
            'id': 'leave-1',
            'startDate': '2026-11-02',
            'endDate': '2026-11-03',
            'totalDays': 2,
            'reason': 'Keperluan keluarga',
            'status': 'AP',
            'created': '2026-11-01 09:00:00',
          },
        ]),
      ),
    );

    final rows = await repository.myRequests(
      month: DateTime(2026, 11),
      status: LeaveStatus.approved,
    );

    final request = adapter.requests.single;
    expect(request.uri.path, '/api/leave/my');
    expect(request.queryParameters, {
      'month': '11',
      'year': '2026',
      'status': 'AP',
    });
    expect(rows, hasLength(1));
    expect(rows.first.id, 'leave-1');
    expect(rows.first.status, LeaveStatus.approved);
    expect(rows.first.totalDays, 2);
  });

  test('maps WA to the waiting filter', () async {
    final (:repository, :adapter) = _build((_) => _json(_success([])));

    await repository.myRequests(
      month: DateTime(2026, 11),
      status: LeaveStatus.pending,
    );

    expect(adapter.requests.single.queryParameters['status'], 'WA');
  });

  test('parses the detail and its approval chain in step order', () async {
    final (:repository, :adapter) = _build((options) {
      if (options.uri.path == '/api/leave/leave-1') {
        return _json(
          _success({
            'id': 'leave-1',
            'startDate': '2026-10-28',
            'endDate': '2026-10-29',
            'totalDays': 2,
            'reason': 'Keperluan keluarga',
            'status': 'AP',
            'created': '2026-10-26 08:40:00',
          }),
        );
      }
      return _json(
        _success([
          {
            'id': 'h2',
            'stepLevel': 2,
            'action': 'PENDING',
            'notes': 'Menunggu persetujuan Siti Aminah',
            'actionAt': '2026-10-27 11:00:00',
          },
          {
            'id': 'h1',
            'stepLevel': 1,
            'action': 'APPROVED',
            'notes': 'Disetujui oleh Budi Santoso',
            'actionAt': '2026-10-27 10:15:00',
          },
        ]),
      );
    });

    final detail = await repository.detail('leave-1');
    final history = await repository.approvalHistory('leave-1');

    expect(detail.title, 'Keperluan keluarga');
    expect(history.map((step) => step.stepLevel), [1, 2]);
    expect(history.first.approverName, 'Budi Santoso');
    expect(history.last.decidedAt, isNull);
    expect(
      adapter.requests.last.uri.path,
      '/api/leave/leave-1/approval-history',
    );
  });

  test('throws NotFound when the detail payload is empty', () async {
    final (:repository, adapter: _) = _build((_) => _json(_success(null)));

    await expectLater(
      repository.detail('missing'),
      throwsA(
        isA<NotFoundFailure>().having(
          (error) => error.message,
          'message',
          AppStrings.leaveNotFound,
        ),
      ),
    );
  });

  test('parses the pending approver queue', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(
        _success([
          {
            'historyId': 'h1',
            'documentId': 'leave-1',
            'documentNo': 'CUTI-2026-0001',
            'requesterName': 'Jovi',
            'startDate': '2026-10-28',
            'endDate': '2026-10-29',
            'totalDays': 2,
            'reason': 'Keperluan keluarga',
            'attachmentUrls': ['/api/files/Surat_Dokter.pdf'],
            'delegateUserName': 'Budi Santoso',
            'submittedAt': '2026-10-26 08:40:00',
            'stepLevel': 1,
          },
        ]),
      ),
    );

    final rows = await repository.pendingApprovals();

    expect(adapter.requests.single.uri.path, '/api/approval/pending/leave');
    expect(rows.single.historyId, 'h1');
    expect(rows.single.requesterName, 'Jovi');
    expect(rows.single.attachments.single.name, 'Surat_Dokter.pdf');
  });

  test('approve posts to the step endpoint without a body', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(
        _success({
          'historyId': 'h1',
          'action': 'APPROVED',
          'stepLevel': 1,
          'documentStatus': 'AP',
          'message': 'Pengajuan disetujui.',
          'finalStep': true,
        }),
      ),
    );

    final result = await repository.approve('h1');

    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.uri.path, '/api/approval/h1/approve');
    expect(request.data, isNull);
    expect(result.documentStatus, LeaveStatus.approved);
    expect(result.message, 'Pengajuan disetujui.');
    expect(result.finalStep, isTrue);
  });

  test('approve posts the typed note in the body', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(
        _success({
          'historyId': 'h1',
          'action': 'APPROVED',
          'stepLevel': 1,
          'documentStatus': 'AP',
          'message': 'Pengajuan disetujui.',
          'finalStep': true,
        }),
      ),
    );

    await repository.approve('h1', notes: '  Sudah dicek  ');

    expect(adapter.requests.single.data, {'notes': 'Sudah dicek'});
  });

  test(
    'reject uses the reject endpoint and keeps the server message',
    () async {
      final (:repository, :adapter) = _build(
        (_) => _json(
          _success({
            'historyId': 'h1',
            'action': 'REJECTED',
            'stepLevel': 1,
            'documentStatus': 'RJ',
            'message': 'Pengajuan ditolak karena berkas tidak lengkap.',
            'finalStep': true,
          }),
        ),
      );

      final result = await repository.reject('h1');

      expect(adapter.requests.single.uri.path, '/api/approval/h1/reject');
      expect(result.documentStatus, LeaveStatus.rejected);
      expect(result.message, 'Pengajuan ditolak karena berkas tidak lengkap.');
    },
  );

  test('surfaces a server ERROR message as a failure', () async {
    final (:repository, adapter: _) = _build(
      (_) => _json({
        'status': 'ERROR',
        'message': 'Saldo cuti tidak mencukupi.',
        'data': null,
        'timestamp': '2026-10-26T08:40:00',
      }),
    );

    await expectLater(
      repository.approve('h1'),
      throwsA(
        isA<ServerFailure>().having(
          (error) => error.message,
          'message',
          'Saldo cuti tidak mencukupi.',
        ),
      ),
    );
  });

  test('reads the rejected response body for the error message', () async {
    final (:repository, adapter: _) = _build(
      (_) => _json({
        'status': 'ERROR',
        'message': 'Anda tidak berhak menyetujui dokumen ini.',
        'data': null,
      }, status: 400),
    );

    await expectLater(
      repository.pendingApprovals(),
      throwsA(
        isA<ServerFailure>().having(
          (error) => error.message,
          'message',
          'Anda tidak berhak menyetujui dokumen ini.',
        ),
      ),
    );
  });

  test('sorts the processed documents newest first', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(
        _success([
          {
            'id': 'h1',
            'stepLevel': 1,
            'action': 'APPROVED',
            'notes': 'Disetujui oleh Budi Santoso',
            'actionAt': '2026-10-27 10:15:00',
            'swapLeaveRequestId': 'leave-1',
          },
          {
            'id': 'h3',
            'stepLevel': 3,
            'action': 'APPROVED',
            'notes': 'Disetujui oleh Rizky Pratama',
            'actionAt': '2026-10-28 09:00:00',
            'swapLeaveRequestId': 'leave-2',
          },
        ]),
      ),
    );

    final rows = await repository.decidedHistory();

    expect(adapter.requests.single.uri.path, '/api/approval/history');
    expect(rows.map((step) => step.stepLevel), [3, 1]);
    expect(rows.first.documentId, 'leave-2');
  });

  test('create posts only the allowed fields', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(
        _success({
          'id': 'leave-9',
          'value': 'LR-2611-A8F2B',
          'startDate': '2026-11-20 00:00:00',
          'endDate': '2026-11-22 00:00:00',
          'totalDays': 3,
          'reason': 'Cuti tahunan',
          'attachments': 'att_1.pdf,att_2.jpg',
          'delegateUserId': 'D1',
          'delegateUserName': 'Budi Santoso',
          'status': 'WA',
          'created': '2026-11-18 23:05:05',
        }),
      ),
    );

    final result = await repository.create(
      startDate: DateTime(2026, 11, 20),
      endDate: DateTime(2026, 11, 22),
      title: 'Cuti tahunan',
      reason: 'Cuti tahunan',
      delegateUserId: 'D1',
      attachmentNames: const ['att_1.pdf', 'att_2.jpg'],
    );

    final sent = adapter.requests.single;
    expect(sent.method, 'POST');
    expect(sent.uri.path, '/api/leave');
    expect(sent.data, {
      'startDate': '2026-11-20 00:00:00',
      'endDate': '2026-11-22 00:00:00',
      'title': 'Cuti tahunan',
      'reason': 'Cuti tahunan',
      'delegateUserId': 'D1',
      'attachments': 'att_1.pdf,att_2.jpg',
    });
    final body = sent.data! as Map<String, dynamic>;
    expect(body.containsKey('leaveType'), isFalse);
    expect(body.containsKey('totalDays'), isFalse);

    final request = result.request;
    expect(request.id, 'leave-9');
    expect(request.title, 'Cuti tahunan');
    expect(request.totalDays, 3);
    expect(request.delegation, 'Budi Santoso');
    expect(request.allAttachments, hasLength(2));
  });

  test('create omits the optional fields when empty', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(
        _success({
          'id': 'leave-9',
          'startDate': '2026-11-20 00:00:00',
          'endDate': '2026-11-22 00:00:00',
          'status': 'WA',
          'created': '2026-11-18 23:05:05',
        }),
      ),
    );

    await repository.create(
      startDate: DateTime(2026, 11, 20),
      endDate: DateTime(2026, 11, 22),
      reason: '   ',
      title: '  ',
    );

    expect((adapter.requests.single.data! as Map<String, dynamic>).keys, [
      'startDate',
      'endDate',
    ]);
  });

  test('create surfaces the server validation message', () async {
    final (:repository, adapter: _) = _build(
      (_) => _json({
        'status': 'ERROR',
        'message': 'Saldo cuti tidak mencukupi.',
        'data': null,
      }),
    );

    await expectLater(
      repository.create(
        startDate: DateTime(2026, 11, 20),
        endDate: DateTime(2026, 11, 22),
        reason: 'Cuti tahunan',
      ),
      throwsA(
        isA<ServerFailure>().having(
          (error) => error.message,
          'message',
          'Saldo cuti tidak mencukupi.',
        ),
      ),
    );
  });

  test('loads the delegation options', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(
        _success([
          {
            'adUserId': 'D1',
            'fullName': 'Budi Santoso',
            'name': 'Budi Santoso',
            'username': 'budi.santoso',
          },
          {'adUserId': 'D2', 'name': 'Siti Aminah'},
        ]),
      ),
    );

    final delegates = await repository.delegates();

    expect(adapter.requests.single.uri.path, '/api/leave/delegates');
    expect(delegates.map((delegate) => delegate.id), ['D1', 'D2']);
    expect(delegates.map((delegate) => delegate.name), [
      'Budi Santoso',
      'Siti Aminah',
    ]);
  });

  test('uploads one file through the single endpoint', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(
        _success({
          'attachments': 'att_1.pdf',
          'fileNames': ['att_1.pdf'],
          'fileUrls': ['http://api.test/api/files/att_1.pdf'],
        }),
      ),
    );

    final names = await repository.uploadAttachments([
      LeaveAttachment(
        name: 'Surat.pdf',
        mimeType: 'application/pdf',
        sizeBytes: 3,
        bytes: Uint8List.fromList([1, 2, 3]),
      ),
    ]);

    final sent = adapter.requests.single;
    expect(sent.method, 'POST');
    expect(sent.uri.path, '/api/files/upload');
    final form = sent.data! as FormData;
    expect(form.files.map((entry) => entry.key), ['file']);
    expect(form.files.single.value.filename, 'Surat.pdf');
    expect(names, ['att_1.pdf']);
  });

  test('uploads several files through the multiple endpoint', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(
        _success({
          'attachments': 'att_1.pdf,att_2.jpg',
          'fileNames': ['att_1.pdf', 'att_2.jpg'],
        }),
      ),
    );

    final names = await repository.uploadAttachments([
      LeaveAttachment(
        name: 'Surat.pdf',
        mimeType: 'application/pdf',
        sizeBytes: 3,
        bytes: Uint8List.fromList([1, 2, 3]),
      ),
      LeaveAttachment(
        name: 'Foto.jpg',
        mimeType: 'image/jpeg',
        sizeBytes: 2,
        bytes: Uint8List.fromList([4, 5]),
      ),
    ]);

    final sent = adapter.requests.single;
    expect(sent.uri.path, '/api/files/upload-multiple');
    final form = sent.data! as FormData;
    expect(form.files.map((entry) => entry.key), ['files', 'files']);
    expect(names, ['att_1.pdf', 'att_2.jpg']);
  });
}
