import 'package:hr_app/features/profile/domain/entities/employee_profile.dart';
import 'package:hr_app/features/profile/domain/repositories/profile_repository.dart';

/// In-memory repository used by the profile widget tests.
class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository({this.value, this.failure});

  /// Returned by [me] when set; otherwise the fallback profile is returned so
  /// the page tests keep their session-seeded values.
  EmployeeProfile? value;

  /// Thrown by [me] when set, to exercise the load-error state.
  Object? failure;

  int calls = 0;
  EmployeeProfile? lastFallback;

  @override
  Future<EmployeeProfile> me({EmployeeProfile? fallback}) async {
    calls++;
    lastFallback = fallback;
    final error = failure;
    if (error != null) throw error;
    return value ?? fallback ?? blankEmployeeProfile;
  }
}

const blankEmployeeProfile = EmployeeProfile(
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
