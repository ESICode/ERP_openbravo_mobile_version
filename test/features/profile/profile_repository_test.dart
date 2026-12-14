import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/error/failure.dart';
import 'package:hr_app/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:hr_app/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:hr_app/features/profile/domain/entities/employee_profile.dart';

import 'fake_profile_repository.dart';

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
  'timestamp': '2026-11-24T08:40:00',
};

({ProfileRepositoryImpl repository, _FakeAdapter adapter}) _build(
  ResponseBody Function(RequestOptions options) handler,
) {
  final adapter = _FakeAdapter(handler);
  final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
    ..httpClientAdapter = adapter;
  final remote = ProfileRemoteDataSource(dio: dio);
  return (repository: ProfileRepositoryImpl(remote: remote), adapter: adapter);
}

void main() {
  test('requests the signed-in profile and maps the response', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(
        _success({
          'username': 'budi.santoso',
          'idKaryawan': 'EMP-001',
          'namaLengkap': 'Budi Santoso',
          'nik': '6473875203980001',
          'tempatLahir': 'Sukoharjo',
          'tanggalLahir': '2004-04-10 00:00:00',
          'jenisKelamin': 'P',
          'agama': 'ISLAM',
          'golonganDarah': 'AB',
          'emailPerusahaan': 'budi@company.com',
          'nomorTelepon': '08123456789',
          'alamatDomisili': 'Jl. Merdeka 1',
          'jabatan': 'Staff HR',
          'departemen': 'Human Resources',
          'statusKepegawaian': 'Karyawan tetap',
          'tanggalBergabung': '2020-01-02 00:00:00',
          'atasanLangsung': 'Syahono',
          'namaBank': 'BCA',
          'nomorRekening': '1234567890',
          'namaPemilikRekening': 'Budi Santoso',
        }),
      ),
    );

    final profile = await repository.me(fallback: blankEmployeeProfile);

    final request = adapter.requests.single;
    expect(request.method, 'GET');
    expect(request.uri.path, '/api/profile/me');
    expect(profile.personal.fullName, 'Budi Santoso');
    expect(profile.personal.userId, 'budi.santoso');
    expect(profile.personal.gender, 'Perempuan');
    expect(profile.personal.religion, 'Islam');
    expect(profile.employment.employeeId, 'EMP-001');
    expect(profile.bankAccount.bankName, 'BCA');
  });

  test('applies the fallback to fields the API leaves empty', () async {
    final (:repository, :adapter) = _build(
      (_) => _json(
        _success({
          'namaLengkap': 'Budi Santoso',
          'emailPerusahaan': 'budi@company.com',
        }),
      ),
    );

    const fallback = EmployeeProfile(
      personal: PersonalData(
        fullName: 'Sesi',
        email: 'sesi@exmp.com',
        userId: 'AD-1',
        nik: '',
        npwp: '',
        birthPlace: '',
        birthDate: null,
        gender: '',
        religion: '',
        bloodType: '',
      ),
      contact: ContactAddress(
        companyEmail: 'sesi@exmp.com',
        personalEmail: 'pribadi@exmp.com',
        phone: '',
        ktpAddress: 'Alamat KTP',
        domicileAddress: '',
      ),
      emergency: EmergencyContact(
        name: 'Ibu',
        phone: '08123456789',
        relationship: 'Ibu kandung',
        address: 'Rumah',
      ),
      bankAccount: BankAccount(
        bankName: '',
        accountNumber: '',
        accountHolderName: '',
      ),
      employment: EmploymentData(
        employeeId: '',
        position: '',
        department: '',
        workLocation: 'Kantor Pusat',
        employmentStatus: '',
        joinDate: null,
        supervisor: '',
      ),
    );

    final profile = await repository.me(fallback: fallback);

    expect(adapter.requests, hasLength(1));
    expect(profile.personal.fullName, 'Budi Santoso');
    expect(profile.personal.userId, 'AD-1');
    expect(profile.contact.personalEmail, 'pribadi@exmp.com');
    expect(profile.contact.ktpAddress, 'Alamat KTP');
    expect(profile.emergency.name, 'Ibu');
    expect(profile.employment.workLocation, 'Kantor Pusat');
  });

  test('surfaces the middleware message on a failed envelope', () async {
    final (:repository, :adapter) = _build(
      (_) => _json({
        'status': 'ERROR',
        'message': 'Profil karyawan tidak ditemukan.',
        'data': null,
        'timestamp': '2026-11-24T08:40:00',
      }),
    );

    await expectLater(
      repository.me(),
      throwsA(
        isA<ServerFailure>().having(
          (error) => error.message,
          'message',
          'Profil karyawan tidak ditemukan.',
        ),
      ),
    );
    expect(adapter.requests, hasLength(1));
  });

  test('maps a 401 to UnauthorizedFailure', () async {
    final (:repository, :adapter) = _build(
      (_) => _json({'status': 'ERROR', 'message': 'Unauthorized'}, status: 401),
    );

    await expectLater(repository.me(), throwsA(isA<UnauthorizedFailure>()));
    expect(adapter.requests, hasLength(1));
  });
}
