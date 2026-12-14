import '../../../../core/l10n/app_strings.dart';
import '../../../../core/network/api_date.dart';
import '../../domain/entities/employee_profile.dart';

/// Maps `GET /api/profile/me` (`EmployeeProfileDto`) to [EmployeeProfile].
///
/// The middleware uses Indonesian keys. Fields it does not return (personal
/// email, KTP address, emergency contact and work location) keep the value from
/// [toEntity]'s `fallback`; they are never cleared by a load.
class EmployeeProfileDto {
  const EmployeeProfileDto({
    this.username = '',
    this.idKaryawan = '',
    this.namaLengkap = '',
    this.firstname = '',
    this.lastname = '',
    this.nik = '',
    this.npwp = '',
    this.tempatLahir = '',
    this.tanggalLahir,
    this.jenisKelamin = '',
    this.agama = '',
    this.golonganDarah = '',
    this.emailPerusahaan = '',
    this.nomorTelepon = '',
    this.alamatDomisili = '',
    this.jabatan = '',
    this.departemen = '',
    this.statusKepegawaian = '',
    this.tanggalBergabung,
    this.atasanLangsung = '',
    this.namaBank = '',
    this.nomorRekening = '',
    this.namaPemilikRekening = '',
  });

  final String username;
  final String idKaryawan;
  final String namaLengkap;
  final String firstname;
  final String lastname;
  final String nik;
  final String npwp;
  final String tempatLahir;
  final DateTime? tanggalLahir;
  final String jenisKelamin;
  final String agama;
  final String golonganDarah;
  final String emailPerusahaan;
  final String nomorTelepon;
  final String alamatDomisili;
  final String jabatan;
  final String departemen;
  final String statusKepegawaian;
  final DateTime? tanggalBergabung;
  final String atasanLangsung;
  final String namaBank;
  final String nomorRekening;
  final String namaPemilikRekening;

  factory EmployeeProfileDto.fromJson(Map<String, dynamic> json) {
    return EmployeeProfileDto(
      username: _string(json['username']),
      idKaryawan: _string(json['idKaryawan']),
      namaLengkap: _string(json['namaLengkap']),
      firstname: _string(json['firstname']),
      lastname: _string(json['lastname']),
      nik: _string(json['nik']),
      npwp: _string(json['npwp']),
      tempatLahir: _string(json['tempatLahir']),
      tanggalLahir: parseApiDate(json['tanggalLahir']),
      jenisKelamin: _string(json['jenisKelamin']),
      agama: _string(json['agama']),
      golonganDarah: _string(json['golonganDarah']),
      emailPerusahaan: _string(json['emailPerusahaan']),
      nomorTelepon: _string(json['nomorTelepon']),
      alamatDomisili: _string(json['alamatDomisili']),
      jabatan: _string(json['jabatan']),
      departemen: _string(json['departemen']),
      statusKepegawaian: _string(json['statusKepegawaian']),
      tanggalBergabung: parseApiDate(json['tanggalBergabung']),
      atasanLangsung: _string(json['atasanLangsung']),
      namaBank: _string(json['namaBank']),
      nomorRekening: _string(json['nomorRekening']),
      namaPemilikRekening: _string(json['namaPemilikRekening']),
    );
  }

  /// Builds the entity, using [fallback] for fields the API left blank.
  ///
  /// The fallback is the current profile: session-seeded values on the first
  /// load, or the user's in-memory edits on a refresh. Because the endpoint has
  /// no personal-email, KTP-address, emergency-contact or work-location field,
  /// those keep their local values.
  EmployeeProfile toEntity({EmployeeProfile? fallback}) {
    final current = fallback ?? _blankProfile;

    return EmployeeProfile(
      personal: PersonalData(
        fullName: _firstNonEmpty([
          namaLengkap,
          '$firstname $lastname',
          current.personal.fullName,
        ]),
        email: _firstNonEmpty([emailPerusahaan, current.personal.email]),
        userId: _firstNonEmpty([username, current.personal.userId]),
        nik: _firstNonEmpty([nik, current.personal.nik]),
        npwp: _firstNonEmpty([npwp, current.personal.npwp]),
        birthPlace: _firstNonEmpty([tempatLahir, current.personal.birthPlace]),
        birthDate: tanggalLahir ?? current.personal.birthDate,
        gender:
            _normalizeOption(jenisKelamin, AppStrings.genderOptions, const {
              'L': 'Laki-laki',
              'P': 'Perempuan',
            }) ??
            current.personal.gender,
        religion:
            _normalizeOption(agama, AppStrings.religionOptions) ??
            current.personal.religion,
        bloodType:
            _normalizeOption(golonganDarah, AppStrings.bloodTypeOptions, const {
              '0': 'O',
            }) ??
            current.personal.bloodType,
      ),
      contact: ContactAddress(
        companyEmail: _firstNonEmpty([
          emailPerusahaan,
          current.contact.companyEmail,
        ]),
        // No personal-email field in the API.
        personalEmail: current.contact.personalEmail,
        phone: _firstNonEmpty([nomorTelepon, current.contact.phone]),
        // No KTP-address field in the API.
        ktpAddress: current.contact.ktpAddress,
        domicileAddress: _firstNonEmpty([
          alamatDomisili,
          current.contact.domicileAddress,
        ]),
      ),
      // The API has no emergency-contact fields.
      emergency: current.emergency,
      bankAccount: BankAccount(
        bankName: _firstNonEmpty([namaBank, current.bankAccount.bankName]),
        accountNumber: _firstNonEmpty([
          nomorRekening,
          current.bankAccount.accountNumber,
        ]),
        accountHolderName: _firstNonEmpty([
          namaPemilikRekening,
          current.bankAccount.accountHolderName,
        ]),
      ),
      employment: EmploymentData(
        employeeId: _firstNonEmpty([idKaryawan, current.employment.employeeId]),
        position: _firstNonEmpty([jabatan, current.employment.position]),
        department: _firstNonEmpty([departemen, current.employment.department]),
        // No work-location field in the API.
        workLocation: current.employment.workLocation,
        employmentStatus: _firstNonEmpty([
          statusKepegawaian,
          current.employment.employmentStatus,
        ]),
        joinDate: tanggalBergabung ?? current.employment.joinDate,
        supervisor: _firstNonEmpty([
          atasanLangsung,
          current.employment.supervisor,
        ]),
      ),
    );
  }

  static String _string(Object? value) {
    if (value is String) return value.trim();
    return '';
  }

  static String _firstNonEmpty(List<String> values) {
    for (final value in values) {
      final trimmed = value.trim();
      if (trimmed.isNotEmpty) return trimmed;
    }
    return '';
  }

  /// Matches [raw] against the app's option labels, ignoring case.
  ///
  /// ERP databases often store short codes (`L`, `P`) or upper-case labels
  /// (`ISLAM`). Known codes are mapped through [aliases]; anything else is kept
  /// so no server value silently disappears.
  static String? _normalizeOption(
    String raw,
    List<String> options, [
    Map<String, String> aliases = const {},
  ]) {
    final value = raw.trim();
    if (value.isEmpty) return null;

    final upper = value.toUpperCase();
    final alias = aliases[upper];
    if (alias != null) return alias;

    for (final option in options) {
      if (option.toUpperCase() == upper) return option;
    }
    return value;
  }

  static const EmployeeProfile _blankProfile = EmployeeProfile(
    personal: PersonalData(
      fullName: '',
      nik: '',
      npwp: '',
      birthPlace: '',
      birthDate: null,
      gender: '',
      religion: '',
      bloodType: '',
    ),
    contact: ContactAddress(
      companyEmail: '',
      personalEmail: '',
      phone: '',
      ktpAddress: '',
      domicileAddress: '',
    ),
    emergency: EmergencyContact(
      name: '',
      phone: '',
      relationship: '',
      address: '',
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
      workLocation: '',
      employmentStatus: '',
      joinDate: null,
      supervisor: '',
    ),
  );
}
