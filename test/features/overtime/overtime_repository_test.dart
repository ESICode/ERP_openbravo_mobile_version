import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/features/overtime/data/datasources/overtime_remote_datasource.dart';
import 'package:hr_app/features/overtime/data/repositories/overtime_repository_impl.dart';
import 'package:hr_app/features/overtime/domain/entities/overtime_request.dart';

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
  'timestamp': '2026-11-19T10:15:00',
};

({OvertimeRepositoryImpl repository, _FakeAdapter adapter}) _build(
  ResponseBody Function(RequestOptions options) handler,
) {
  final adapter = _FakeAdapter(handler);
  final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
    ..httpClientAdapter = adapter;
  final remote = OvertimeRemoteDataSource(dio: dio);
  return (repository: OvertimeRepositoryImpl(remote: remote), adapter: adapter);
}

void main() {
  test('requests the month, year and status filters', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(
        _success([
          {
            'id': 'overtime-1',
            'overtimeDate': '2026-11-17 00:00:00',
            'title': 'Lembur Closing Laporan Bulanan',
            'duration': 150,
            'breakDuration': 30,
            'reason': 'Closing laporan bulanan',
            'status': 'AP',
            'created': '2026-11-16 09:00:00',
          },
        ]),
      ),
    );

    final rows = await repository.myRequests(
      month: DateTime(2026, 11),
      status: OvertimeStatus.approved,
    );

    final request = adapter.requests.single;
    expect(request.uri.path, '/api/overtime/my');
    expect(request.queryParameters, {
      'month': '11',
      'year': '2026',
      'status': 'AP',
    });
    expect(rows, hasLength(1));
    expect(rows.first.id, 'overtime-1');
    expect(rows.first.title, 'Lembur Closing Laporan Bulanan');
    expect(rows.first.status, OvertimeStatus.approved);
    expect(rows.first.duration, const Duration(hours: 2, minutes: 30));
    expect(rows.first.breakDuration, const Duration(minutes: 30));
  });

  test('maps WA to the waiting filter', () async {
    final (:repository, :adapter) = _build((_) => _json(_success([])));

    await repository.myRequests(
      month: DateTime(2026, 11),
      status: OvertimeStatus.pending,
    );

    expect(adapter.requests.single.queryParameters['status'], 'WA');
  });

  test('derives the duration from afterScheduleOut when absent', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(
        _success({
          'id': 'overtime-1',
          'overtimeDate': '2026-11-17 00:00:00',
          'title': 'Lembur Closing',
          'afterScheduleOut': 180,
          'afterScheduleOutBreak': 30,
          'status': 'WA',
        }),
      ),
    );

    final row = await repository.detail('overtime-1');

    expect(row.duration, const Duration(hours: 2, minutes: 30));
    expect(row.breakDuration, const Duration(minutes: 30));
    // The API total includes the break; the detail splits it again.
    expect(row.afterWorkDuration, const Duration(hours: 2, minutes: 30));
    expect(row.afterBreakDuration, const Duration(minutes: 30));
    expect(row.beforeWorkDuration, Duration.zero);
    expect(row.beforeBreakDuration, Duration.zero);
    expect(row.afterWorkLabel, '02 Jam 30 Menit');
    expect(row.beforeWorkLabel, '-');
  });

  test('splits the before-schedule total into work and break', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(
        _success({
          'id': 'overtime-2',
          'overtimeDate': '2026-11-17 00:00:00',
          'title': 'Persiapan audit',
          'beforeScheduleIn': 135,
          'beforeScheduleBreak': 15,
          'afterScheduleOut': 0,
          'afterScheduleOutBreak': 0,
          'status': 'WA',
        }),
      ),
    );

    final row = await repository.detail('overtime-2');

    expect(row.duration, const Duration(hours: 2));
    expect(row.breakDuration, const Duration(minutes: 15));
    expect(row.beforeWorkDuration, const Duration(hours: 2));
    expect(row.beforeBreakDuration, const Duration(minutes: 15));
    expect(row.beforeWorkLabel, '02 Jam 00 Menit');
    expect(row.afterWorkLabel, '-');
  });

  test('parses the detail and its approval chain in step order', () async {
    final (:repository, :adapter) = _build((options) {
      if (options.uri.path == '/api/overtime/overtime-1') {
        return _json(
          _success({
            'id': 'overtime-1',
            'overtimeDate': '2026-11-17 00:00:00',
            'title': 'Lembur Closing Laporan Bulanan',
            'duration': 150,
            'breakDuration': 0,
            'reason': 'Closing laporan bulanan',
            'status': 'AP',
            'attachments': 'att_1.pdf',
            'attachmentUrls': ['http://api.test/api/files/att_1.pdf'],
            'created': '2026-11-16 09:00:00',
          }),
        );
      }
      return _json(
        _success([
          {
            'id': 'h2',
            'stepLevel': 2,
            'action': 'PENDING',
            'notes': 'Menunggu persetujuan Sarah Aisyawa',
          },
          {
            'id': 'h1',
            'stepLevel': 1,
            'action': 'APPROVED',
            'notes': 'Disetujui oleh Sambal Mitra',
            'actionAt': '2026-11-18 10:00:00',
          },
        ]),
      );
    });

    final request = await repository.detail('overtime-1');
    final approvals = await repository.approvalHistory('overtime-1');

    expect(request.title, 'Lembur Closing Laporan Bulanan');
    expect(request.attachments, hasLength(1));
    expect(request.attachments.single.name, 'att_1.pdf');
    expect(
      request.attachments.single.url,
      'http://api.test/api/files/att_1.pdf',
    );
    expect(approvals.map((step) => step.stepLevel), [1, 2]);
    expect(approvals.first.approverName, 'Sambal Mitra');
    expect(approvals.first.status, OvertimeStatus.approved);
    expect(approvals.last.status, OvertimeStatus.pending);
    expect(approvals.last.decidedAt, isNull);
  });

  test('create posts the after-schedule fields only', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(
        _success({
          'id': 'overtime-9',
          'overtimeDate': '2026-11-17 00:00:00',
          'title': 'Lembur Closing Laporan Bulanan',
          'duration': 150,
          'breakDuration': 30,
          'reason': 'Closing laporan bulanan',
          'status': 'WA',
          'created': '2026-11-16 09:00:00',
        }),
      ),
    );

    final result = await repository.create(
      date: DateTime(2026, 11, 17),
      title: 'Lembur Closing Laporan Bulanan',
      afterDurationMinutes: 150,
      afterBreakMinutes: 30,
      beforeDurationMinutes: 0,
      beforeBreakMinutes: 0,
      reason: 'Closing laporan bulanan',
      attachmentNames: const ['att_1.pdf'],
    );

    final sent = adapter.requests.single;
    expect(sent.method, 'POST');
    expect(sent.uri.path, '/api/overtime');
    expect(sent.data, {
      'overtimeDate': '2026-11-17 00:00:00',
      'title': 'Lembur Closing Laporan Bulanan',
      'afterScheduleOut': 180,
      'afterScheduleOutBreak': 30,
      'reason': 'Closing laporan bulanan',
      'attachments': 'att_1.pdf',
    });
    final body = sent.data! as Map<String, dynamic>;
    expect(body.containsKey('beforeScheduleIn'), isFalse);
    expect(body.containsKey('beforeScheduleBreak'), isFalse);
    expect(body.containsKey('duration'), isFalse);
    expect(body.containsKey('breakDuration'), isFalse);
    expect(body.containsKey('scheduleStart'), isFalse);
    expect(body.containsKey('scheduleEnd'), isFalse);
    final request = result.request;
    expect(request.id, 'overtime-9');
    expect(request.duration, const Duration(hours: 2, minutes: 30));
  });

  test('create posts the before-schedule fields only', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(
        _success({
          'id': 'overtime-10',
          'overtimeDate': '2026-11-17 00:00:00',
          'beforeScheduleIn': 180,
          'beforeScheduleBreak': 30,
          'duration': 150,
          'breakDuration': 30,
          'status': 'WA',
          'created': '2026-11-16 09:00:00',
        }),
      ),
    );

    final result = await repository.create(
      date: DateTime(2026, 11, 17),
      title: ' Persiapan closing ',
      afterDurationMinutes: 0,
      afterBreakMinutes: 0,
      beforeDurationMinutes: 150,
      beforeBreakMinutes: 30,
    );

    final sent = adapter.requests.single;
    expect(sent.data, {
      'overtimeDate': '2026-11-17 00:00:00',
      'title': 'Persiapan closing',
      'beforeScheduleIn': 180,
      'beforeScheduleBreak': 30,
    });
    final body = sent.data! as Map<String, dynamic>;
    expect(body.containsKey('afterScheduleOut'), isFalse);
    expect(body.containsKey('afterScheduleOutBreak'), isFalse);
    final request = result.request;
    expect(request.duration, const Duration(hours: 2, minutes: 30));
    expect(request.breakDuration, const Duration(minutes: 30));
  });

  test('create sends both schedule sides and omits empty extras', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(
        _success({
          'id': 'overtime-9',
          'overtimeDate': '2026-11-17 00:00:00',
          'status': 'WA',
        }),
      ),
    );

    await repository.create(
      date: DateTime(2026, 11, 17),
      title: 'Lembur singkat',
      afterDurationMinutes: 60,
      afterBreakMinutes: 0,
      beforeDurationMinutes: 30,
      beforeBreakMinutes: 15,
    );

    expect(adapter.requests.single.data, {
      'overtimeDate': '2026-11-17 00:00:00',
      'title': 'Lembur singkat',
      'beforeScheduleIn': 45,
      'beforeScheduleBreak': 15,
      'afterScheduleOut': 60,
      'afterScheduleOutBreak': 0,
    });
  });

  test('derives duration from before-schedule fields when absent', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(
        _success([
          {
            'id': 'overtime-2',
            'overtimeDate': '2026-11-17 00:00:00',
            'beforeScheduleIn': 180,
            'beforeScheduleBreak': 30,
            'status': 'WA',
            'created': '2026-11-16 09:00:00',
          },
        ]),
      ),
    );

    final rows = await repository.myRequests();

    expect(rows.single.duration, const Duration(hours: 2, minutes: 30));
    expect(rows.single.breakDuration, const Duration(minutes: 30));
  });

  test('upload returns the names from a single-file response', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(
        _success({
          'fileName': 'att_1.pdf',
          'originalFileName': 'bukti.pdf',
          'fileUrl': 'http://api.test/api/files/att_1.pdf',
        }),
      ),
    );

    final names = await repository.uploadAttachments([
      OvertimeAttachment(
        name: 'bukti.pdf',
        mimeType: 'application/pdf',
        sizeBytes: 4,
        bytes: Uint8List.fromList([1, 2, 3, 4]),
      ),
    ]);

    expect(adapter.requests.single.uri.path, '/api/files/upload');
    expect(names, ['att_1.pdf']);
  });
}
