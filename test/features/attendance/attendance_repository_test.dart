import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/features/attendance/data/datasources/attendance_remote_datasource.dart';
import 'package:hr_app/features/attendance/data/repositories/attendance_repository_impl.dart';
import 'package:hr_app/features/attendance/domain/entities/attendance_clock.dart';
import 'package:hr_app/features/attendance/domain/entities/attendance_record.dart';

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

Map<String, dynamic> _success(Object? data, {String message = 'ok'}) => {
  'status': 'SUCCESS',
  'message': message,
  'data': data,
  'timestamp': '2026-11-19T10:15:00',
};

({AttendanceRepositoryImpl repository, _FakeAdapter adapter}) _build(
  ResponseBody Function(RequestOptions options) handler,
) {
  final adapter = _FakeAdapter(handler);
  final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
    ..httpClientAdapter = adapter;
  final remote = AttendanceRemoteDataSource(dio: dio);
  return (
    repository: AttendanceRepositoryImpl(remote: remote),
    adapter: adapter,
  );
}

void main() {
  test('requests the month and year filters', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(
        _success([
          {
            'id': 'att-1',
            'adUserId': '1',
            'reason': 'Kendala mesin / aplikasi',
            'catatanMasuk': 'Kendala mesin / aplikasi',
            'jamMasuk': '2026-11-16 08:00:00',
            'jamKeluar': '2026-11-16 17:00:00',
            'status': 'WA',
            'created': '2026-11-16 09:00:00',
          },
        ]),
      ),
    );

    final rows = await repository.myRequests(month: DateTime(2026, 11));

    final request = adapter.requests.single;
    expect(request.method, 'GET');
    expect(request.uri.path, '/api/attendance/manual/my');
    expect(request.queryParameters, {'month': '11', 'year': '2026'});
    expect(rows, hasLength(1));
    expect(rows.first.id, 'att-1');
    expect(rows.first.status, AttendanceStatus.pending);
    expect(rows.first.jamMasuk, DateTime(2026, 11, 16, 8));
  });

  test('maps the status filter to the API code', () async {
    final (:repository, :adapter) = _build((_) => _json(_success([])));

    await repository.myRequests(
      month: DateTime(2026, 11),
      status: AttendanceStatus.approved,
    );

    expect(adapter.requests.single.queryParameters['status'], 'AP');
  });

  test('create posts the clock fields and both notes', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(
        _success({
          'id': 'att-9',
          'reason': 'Kendala mesin',
          'catatanMasuk': 'Kendala mesin',
          'catatanKeluar': 'Lupa presensi pulang',
          'jamMasuk': '2026-11-16 08:00:00',
          'jamKeluar': '2026-11-16 17:00:00',
          'status': 'WA',
          'created': '2026-11-16 09:00:00',
        }, message: 'Pengajuan diterima.'),
      ),
    );

    final result = await repository.create(
      jamMasuk: DateTime(2026, 11, 16, 8),
      jamKeluar: DateTime(2026, 11, 16, 17),
      reason: 'Kendala mesin',
      catatanMasuk: 'Kendala mesin',
      catatanKeluar: 'Lupa presensi pulang',
    );

    final sent = adapter.requests.single;
    expect(sent.method, 'POST');
    expect(sent.uri.path, '/api/attendance/manual');
    expect(sent.data, {
      'reason': 'Kendala mesin',
      'jamMasuk': '2026-11-16 08:00:00',
      'catatanMasuk': 'Kendala mesin',
      'jamKeluar': '2026-11-16 17:00:00',
      'catatanKeluar': 'Lupa presensi pulang',
    });
    expect(result.record.id, 'att-9');
    expect(result.message, 'Pengajuan diterima.');
  });

  test('omits an empty clock-out note', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(_success({'id': 'att-10', 'status': 'WA'})),
    );

    await repository.create(
      jamMasuk: DateTime(2026, 11, 16, 8),
      jamKeluar: DateTime(2026, 11, 16, 17),
      reason: 'Kendala mesin',
      catatanMasuk: 'Kendala mesin',
    );

    final body = adapter.requests.single.data! as Map<String, dynamic>;
    expect(body.containsKey('catatanKeluar'), isFalse);
    expect(body['catatanMasuk'], 'Kendala mesin');
  });

  test('omits the empty clock-out from the payload', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(_success({'id': 'att-11', 'status': 'WA'})),
    );

    await repository.create(
      jamMasuk: DateTime(2026, 11, 16, 8),
      reason: 'Kendala mesin',
      catatanMasuk: 'Kendala mesin',
    );

    final body = adapter.requests.single.data! as Map<String, dynamic>;
    expect(body.containsKey('jamKeluar'), isFalse);
    expect(body['jamMasuk'], '2026-11-16 08:00:00');
  });

  test('sends only the clock-out when the clock-in is empty', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(_success({'id': 'att-12', 'status': 'WA'})),
    );

    await repository.create(
      jamKeluar: DateTime(2026, 11, 16, 17),
      reason: 'Lupa presensi masuk',
      catatanKeluar: 'Lupa presensi masuk',
    );

    final body = adapter.requests.single.data! as Map<String, dynamic>;
    expect(body.containsKey('jamMasuk'), isFalse);
    expect(body.containsKey('catatanMasuk'), isFalse);
    expect(body['jamKeluar'], '2026-11-16 17:00:00');
    expect(body['reason'], 'Lupa presensi masuk');
  });

  test('loads the approval chain sorted by step level', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(
        _success([
          {
            'id': 'h2',
            'stepLevel': 2,
            'action': 'WA',
            'notes': 'Menunggu persetujuan Sarah Aisyawa',
          },
          {
            'id': 'h1',
            'stepLevel': 1,
            'action': 'AP',
            'notes': 'Disetujui oleh Sambal Mitra',
            'actionAt': '2026-11-18 10:00:00',
          },
        ]),
      ),
    );

    final steps = await repository.approvalHistory('att-1');

    expect(
      adapter.requests.single.uri.path,
      '/api/attendance/manual/att-1/approval-history',
    );
    expect(steps.map((step) => step.stepLevel), [1, 2]);
    expect(steps.first.isApproved, isTrue);
    expect(steps.first.actionAt, DateTime(2026, 11, 18, 10));
    expect(steps.last.actionAt, isNull);
  });

  test('sends one attachment name through the attachments field', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(_success({'id': 'att-13', 'status': 'WA'})),
    );

    await repository.create(
      jamMasuk: DateTime(2026, 11, 16, 8),
      reason: 'Kendala mesin',
      attachmentNames: const ['foto.jpg'],
    );

    final body = adapter.requests.single.data! as Map<String, dynamic>;
    expect(body['attachments'], 'foto.jpg');
    expect(body.containsKey('attachmentList'), isFalse);
  });

  test('sends several attachment names in both fields', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(_success({'id': 'att-14', 'status': 'WA'})),
    );

    await repository.create(
      jamMasuk: DateTime(2026, 11, 16, 8),
      reason: 'Kendala mesin',
      attachmentNames: const ['foto.jpg', 'surat.png'],
    );

    final body = adapter.requests.single.data! as Map<String, dynamic>;
    expect(body['attachments'], 'foto.jpg,surat.png');
    expect(body['attachmentList'], ['foto.jpg', 'surat.png']);
  });

  test('uploads one photo through the single endpoint', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(
        _success({
          'fileName': 'foto.jpg',
          'fileNames': ['foto.jpg'],
        }),
      ),
    );

    final names = await repository.uploadAttachments([
      AttendanceAttachment(
        name: 'foto.jpg',
        mimeType: 'image/jpeg',
        sizeBytes: 3,
        bytes: Uint8List.fromList([1, 2, 3]),
      ),
    ]);

    final sent = adapter.requests.single;
    expect(sent.method, 'POST');
    expect(sent.uri.path, '/api/files/upload');
    final form = sent.data! as FormData;
    expect(form.files.map((entry) => entry.key), ['file']);
    expect(form.files.single.value.filename, 'foto.jpg');
    expect(names, ['foto.jpg']);
  });

  test('uploads several photos through the multiple endpoint', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(
        _success({
          'fileNames': ['foto.jpg', 'surat.png'],
        }),
      ),
    );

    final names = await repository.uploadAttachments([
      AttendanceAttachment(
        name: 'foto.jpg',
        mimeType: 'image/jpeg',
        sizeBytes: 3,
        bytes: Uint8List.fromList([1, 2, 3]),
      ),
      AttendanceAttachment(
        name: 'surat.png',
        mimeType: 'image/png',
        sizeBytes: 2,
        bytes: Uint8List.fromList([4, 5]),
      ),
    ]);

    final sent = adapter.requests.single;
    expect(sent.uri.path, '/api/files/upload-multiple');
    final form = sent.data! as FormData;
    expect(form.files.map((entry) => entry.key), ['files', 'files']);
    expect(names, ['foto.jpg', 'surat.png']);
  });

  test('posts the clock-in body and reads the echoed clock', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(
        _success({
          'jamMasuk': '2026-11-19 08:00:00',
          'jamKeluar': null,
        }, message: 'Presensi berhasil dikirim.'),
      ),
    );

    final result = await repository.clock(
      type: AttendanceClockType.clockIn,
      lokasi: '-6.208800,106.845600',
      timestamp: DateTime(2026, 11, 19, 8),
      catatan: 'Masuk tepat waktu',
      attachmentName: 'att_261119_5bcaf5.jpeg',
    );

    final sent = adapter.requests.single;
    expect(sent.method, 'POST');
    expect(sent.uri.path, '/api/attendance/clock');
    expect(sent.data, {
      'type': 'IN',
      'lokasi': '-6.208800,106.845600',
      'catatan': 'Masuk tepat waktu',
      'attachments': 'att_261119_5bcaf5.jpeg',
      'timestamp': '2026-11-19 08:00:00',
    });
    expect(result.message, 'Presensi berhasil dikirim.');
    expect(result.clockIn, DateTime(2026, 11, 19, 8));
    expect(result.clockOut, isNull);
  });

  test(
    'gets today\'s attendance and converts the clocks to local time',
    () async {
      final (:repository, :adapter) = _build(
        (_) => _json(
          _success({
            'id': 'att-today',
            'jamMasuk': '2026-12-04T02:33:15.194Z',
            'jamKeluar': '2026-12-04T10:05:00.000Z',
          }),
        ),
      );

      final today = await repository.today();

      final sent = adapter.requests.single;
      expect(sent.method, 'GET');
      expect(sent.uri.path, '/api/attendance/today');
      expect(today?.id, 'att-today');
      expect(
        today?.jamMasuk,
        DateTime.parse('2026-12-04T02:33:15.194Z').toLocal(),
      );
      expect(
        today?.jamKeluar,
        DateTime.parse('2026-12-04T10:05:00.000Z').toLocal(),
      );
      expect(today?.isComplete, isTrue);
    },
  );

  test('treats an empty or missing today record as null', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(_success(<String, dynamic>{})),
    );

    expect(await repository.today(), isNull);
    expect(adapter.requests.single.uri.path, '/api/attendance/today');
  });

  test('treats a 404 today response as no record', () async {
    final (:repository, :adapter) = _build(
      (_) => _json({'status': 'ERROR', 'message': 'not found'}, status: 404),
    );

    expect(await repository.today(), isNull);
  });

  test('omits an empty clock note but sends the clock-out type', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(_success({'jamKeluar': '2026-11-19 17:00:00'})),
    );

    await repository.clock(
      type: AttendanceClockType.clockOut,
      lokasi: '-6.208800,106.845600',
      timestamp: DateTime(2026, 11, 19, 17),
      attachmentName: 'selfie.jpg',
    );

    final body = adapter.requests.single.data! as Map<String, dynamic>;
    expect(body['type'], 'OUT');
    expect(body.containsKey('catatan'), isFalse);
    expect(body['attachments'], 'selfie.jpg');
    expect(body['timestamp'], '2026-11-19 17:00:00');
  });
}
