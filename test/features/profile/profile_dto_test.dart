import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/features/profile/data/models/employee_profile_dto.dart';
import 'package:hr_app/features/profile/domain/entities/employee_profile.dart';

import 'fake_profile_repository.dart';

const _fallback = EmployeeProfile(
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

void main() {
  test('maps every field returned by the profile endpoint', () {
    final dto = EmployeeProfileDto.fromJson({
      'username': 'budi.santoso',
      'bpartnerId': 'BP-1',
      'idKaryawan': 'EMP-001',
      'namaLengkap': 'Budi Santoso',
      'firstname': 'Budi',
      'lastname': 'Santoso',
      'nik': '6473875203980001',
      'npwp': '012345678901234',
      'tempatLahir': 'Sukoharjo',
      'tanggalLahir': '2004-04-10 00:00:00',
      'jenisKelamin': 'L',
      'agama': 'ISLAM',
      'golonganDarah': 'O',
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
    });

    final profile = dto.toEntity(fallback: blankEmployeeProfile);

    expect(profile.personal.fullName, 'Budi Santoso');
    expect(profile.personal.email, 'budi@company.com');
    expect(profile.personal.userId, 'budi.santoso');
    expect(profile.personal.nik, '6473875203980001');
    expect(profile.personal.npwp, '012345678901234');
    expect(profile.personal.birthPlace, 'Sukoharjo');
    expect(profile.personal.birthDate, DateTime(2004, 4, 10));
    expect(profile.personal.gender, 'Laki-laki');
    expect(profile.personal.religion, 'Islam');
    expect(profile.personal.bloodType, 'O');

    expect(profile.contact.companyEmail, 'budi@company.com');
    expect(profile.contact.phone, '08123456789');
    expect(profile.contact.domicileAddress, 'Jl. Merdeka 1');

    expect(profile.employment.employeeId, 'EMP-001');
    expect(profile.employment.position, 'Staff HR');
    expect(profile.employment.department, 'Human Resources');
    expect(profile.employment.employmentStatus, 'Karyawan tetap');
    expect(profile.employment.joinDate, DateTime(2020, 1, 2));
    expect(profile.employment.supervisor, 'Syahono');

    expect(profile.bankAccount.bankName, 'BCA');
    expect(profile.bankAccount.accountNumber, '1234567890');
    expect(profile.bankAccount.accountHolderName, 'Budi Santoso');
  });

  test('keeps local values for fields the API does not return', () {
    final profile = const EmployeeProfileDto().toEntity(fallback: _fallback);

    expect(profile.personal.fullName, 'Sesi');
    expect(profile.personal.email, 'sesi@exmp.com');
    expect(profile.personal.userId, 'AD-1');
    expect(profile.contact.companyEmail, 'sesi@exmp.com');
    expect(profile.contact.personalEmail, 'pribadi@exmp.com');
    expect(profile.contact.ktpAddress, 'Alamat KTP');
    expect(profile.emergency.name, 'Ibu');
    expect(profile.emergency.relationship, 'Ibu kandung');
    expect(profile.employment.workLocation, 'Kantor Pusat');
  });

  test('derives the full name from firstname and lastname', () {
    final profile = EmployeeProfileDto.fromJson({
      'firstname': 'Budi',
      'lastname': 'Santoso',
    }).toEntity(fallback: blankEmployeeProfile);

    expect(profile.personal.fullName, 'Budi Santoso');
  });

  test('maps known codes and keeps unknown option values', () {
    final known = EmployeeProfileDto.fromJson({
      'jenisKelamin': 'P',
      'agama': 'katolik',
      'golonganDarah': '0',
    }).toEntity(fallback: blankEmployeeProfile);

    expect(known.personal.gender, 'Perempuan');
    expect(known.personal.religion, 'Katolik');
    expect(known.personal.bloodType, 'O');

    final unknown = EmployeeProfileDto.fromJson({
      'jenisKelamin': 'X',
      'agama': 'Lainnya',
      'golonganDarah': 'AB+',
    }).toEntity(fallback: blankEmployeeProfile);

    expect(unknown.personal.gender, 'X');
    expect(unknown.personal.religion, 'Lainnya');
    expect(unknown.personal.bloodType, 'AB+');
  });
}
