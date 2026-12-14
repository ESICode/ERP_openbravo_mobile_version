/// Profile data shown on the profile detail pages.
///
/// Plain Dart: the UI owns the text controllers, and [ProfileController]
/// stores the committed values. When the ERP profile endpoint is available,
/// only the controller and a repository change; these shapes stay the same.
class EmployeeProfile {
  const EmployeeProfile({
    required this.personal,
    required this.contact,
    required this.emergency,
    required this.bankAccount,
    required this.employment,
  });

  final PersonalData personal;
  final ContactAddress contact;
  final EmergencyContact emergency;
  final BankAccount bankAccount;
  final EmploymentData employment;

  EmployeeProfile copyWith({
    PersonalData? personal,
    ContactAddress? contact,
    EmergencyContact? emergency,
    BankAccount? bankAccount,
    EmploymentData? employment,
  }) {
    return EmployeeProfile(
      personal: personal ?? this.personal,
      contact: contact ?? this.contact,
      emergency: emergency ?? this.emergency,
      bankAccount: bankAccount ?? this.bankAccount,
      employment: employment ?? this.employment,
    );
  }
}

/// Read-only employment details managed by HRD.
class EmploymentData {
  const EmploymentData({
    required this.employeeId,
    required this.position,
    required this.department,
    required this.workLocation,
    required this.employmentStatus,
    this.joinDate,
    required this.supervisor,
  });

  final String employeeId;
  final String position;
  final String department;
  final String workLocation;
  final String employmentStatus;
  final DateTime? joinDate;
  final String supervisor;
}

/// Rekening bank used for payroll disbursement.
class BankAccount {
  const BankAccount({
    required this.bankName,
    required this.accountNumber,
    required this.accountHolderName,
  });

  final String bankName;
  final String accountNumber;
  final String accountHolderName;

  bool get isComplete =>
      bankName.trim().isNotEmpty &&
      accountNumber.trim().isNotEmpty &&
      accountHolderName.trim().isNotEmpty;

  BankAccount copyWith({
    String? bankName,
    String? accountNumber,
    String? accountHolderName,
  }) {
    return BankAccount(
      bankName: bankName ?? this.bankName,
      accountNumber: accountNumber ?? this.accountNumber,
      accountHolderName: accountHolderName ?? this.accountHolderName,
    );
  }
}

/// Data pribadi: identity fields from the employee record.
///
/// [email] and [userId] mirror the signed-in account. They are seeded from the
/// login session but edited on the same form as the other fields.
class PersonalData {
  const PersonalData({
    required this.fullName,
    this.email = '',
    this.userId = '',
    required this.nik,
    required this.npwp,
    required this.birthPlace,
    required this.birthDate,
    required this.gender,
    required this.religion,
    required this.bloodType,
  });

  final String fullName;
  final String email;
  final String userId;
  final String nik;
  final String npwp;
  final String birthPlace;
  final DateTime? birthDate;
  final String gender;
  final String religion;
  final String bloodType;

  bool get isComplete =>
      fullName.trim().isNotEmpty &&
      nik.trim().isNotEmpty &&
      npwp.trim().isNotEmpty &&
      birthPlace.trim().isNotEmpty &&
      birthDate != null &&
      gender.trim().isNotEmpty &&
      religion.trim().isNotEmpty &&
      bloodType.trim().isNotEmpty;

  PersonalData copyWith({
    String? fullName,
    String? email,
    String? userId,
    String? nik,
    String? npwp,
    String? birthPlace,
    DateTime? birthDate,
    String? gender,
    String? religion,
    String? bloodType,
  }) {
    return PersonalData(
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      userId: userId ?? this.userId,
      nik: nik ?? this.nik,
      npwp: npwp ?? this.npwp,
      birthPlace: birthPlace ?? this.birthPlace,
      birthDate: birthDate ?? this.birthDate,
      gender: gender ?? this.gender,
      religion: religion ?? this.religion,
      bloodType: bloodType ?? this.bloodType,
    );
  }
}

/// Kontak & alamat pribadi.
class ContactAddress {
  const ContactAddress({
    required this.companyEmail,
    required this.personalEmail,
    required this.phone,
    required this.ktpAddress,
    required this.domicileAddress,
  });

  final String companyEmail;
  final String personalEmail;
  final String phone;
  final String ktpAddress;
  final String domicileAddress;

  bool get isComplete =>
      companyEmail.trim().isNotEmpty &&
      personalEmail.trim().isNotEmpty &&
      phone.trim().isNotEmpty &&
      ktpAddress.trim().isNotEmpty &&
      domicileAddress.trim().isNotEmpty;

  ContactAddress copyWith({
    String? companyEmail,
    String? personalEmail,
    String? phone,
    String? ktpAddress,
    String? domicileAddress,
  }) {
    return ContactAddress(
      companyEmail: companyEmail ?? this.companyEmail,
      personalEmail: personalEmail ?? this.personalEmail,
      phone: phone ?? this.phone,
      ktpAddress: ktpAddress ?? this.ktpAddress,
      domicileAddress: domicileAddress ?? this.domicileAddress,
    );
  }
}

/// Kontak darurat.
class EmergencyContact {
  const EmergencyContact({
    required this.name,
    required this.phone,
    required this.relationship,
    required this.address,
  });

  final String name;
  final String phone;
  final String relationship;
  final String address;

  bool get isComplete =>
      name.trim().isNotEmpty &&
      phone.trim().isNotEmpty &&
      relationship.trim().isNotEmpty &&
      address.trim().isNotEmpty;

  EmergencyContact copyWith({
    String? name,
    String? phone,
    String? relationship,
    String? address,
  }) {
    return EmergencyContact(
      name: name ?? this.name,
      phone: phone ?? this.phone,
      relationship: relationship ?? this.relationship,
      address: address ?? this.address,
    );
  }
}
