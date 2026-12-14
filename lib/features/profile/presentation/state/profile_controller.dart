import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/domain/entities/auth_session.dart';
import '../../../auth/presentation/state/auth_controller.dart';
import '../../domain/entities/employee_profile.dart';

final profileControllerProvider =
    NotifierProvider<ProfileController, EmployeeProfile>(ProfileController.new);

/// The employee's display name.
///
/// The profile value comes first so editing `Nama lengkap` on Data pribadi
/// updates the dashboard header, Profil saya, Slip Gaji and the generated PDFs.
/// The profile is seeded from the JWT/session identity, so the fixture name is
/// never shown for a signed-in user; the session and username are fallbacks for
/// a container that has not completed the seed yet.
final profileFullNameProvider = Provider<String>((ref) {
  final fullName = ref
      .watch(profileControllerProvider.select((p) => p.personal.fullName))
      .trim();
  if (fullName.isNotEmpty) return fullName;

  final session = ref.watch(currentSessionProvider);
  final sessionName = session?.displayName.trim() ?? '';
  if (sessionName.isNotEmpty) return sessionName;

  return session?.username.trim() ?? '';
});

/// Employee number shown next to the name, from `Data kepegawaian`.
///
/// The value comes from `GET /api/profile/me` (`idKaryawan`). Until that load
/// finishes, the signed-in `AD_User_ID` from the login response/JWT is shown as
/// a stable fallback.
final profileEmployeeIdProvider = Provider<String>((ref) {
  final employmentId = ref
      .watch(profileControllerProvider.select((p) => p.employment.employeeId))
      .trim();
  if (employmentId.isNotEmpty) return employmentId;
  return ref.watch(currentSessionProvider)?.userId.trim() ?? '';
});

/// Job title (`jabatan`) shown on the identity card.
///
/// Comes from `GET /api/profile/me`; empty until that load finishes or when the
/// backend does not send the field, in which case the line stays hidden.
final profilePositionProvider = Provider<String>((ref) {
  return ref
      .watch(profileControllerProvider.select((p) => p.employment.position))
      .trim();
});

/// Single seam between the profile pages and the data source.
///
/// The controller starts from the login identity, then [hydrate] replaces it
/// with the record returned by `GET /api/profile/me`. The endpoint has no write
/// counterpart yet, so edits are still committed in memory for the rest of the
/// app session; the form pages keep calling the same methods.
///
/// A different account reseeds the whole profile. A name-only change for the
/// same account (for example a restored session refreshed from its JWT) updates
/// only `Nama lengkap`, so edits to contact, emergency and bank data survive.
class ProfileController extends Notifier<EmployeeProfile> {
  String? _sessionUserId;
  String _sessionName = '';

  @override
  EmployeeProfile build() {
    final session = ref.read(currentSessionProvider);
    _sessionUserId = session?.userId;
    _sessionName = _identityName(session);

    ref.listen(currentSessionProvider, (previous, next) {
      final userId = next?.userId;
      final name = _identityName(next);
      if (userId == _sessionUserId && name == _sessionName) return;

      final accountChanged = userId != _sessionUserId;
      _sessionUserId = userId;
      _sessionName = name;

      if (accountChanged) {
        state = _seed(next);
      } else {
        // Same account, changed display name: keep the other profile edits.
        state = state.copyWith(
          personal: state.personal.copyWith(fullName: name),
        );
      }
    });

    return _seed(session);
  }

  static String _identityName(AuthSession? session) {
    final displayName = session?.displayName.trim() ?? '';
    if (displayName.isNotEmpty) return displayName;
    return session?.username.trim() ?? '';
  }

  static String _identityEmail(AuthSession? session) {
    final email = session?.email?.trim() ?? '';
    if (email.isNotEmpty) return email;
    return session?.username.trim() ?? '';
  }

  static EmployeeProfile _seed(AuthSession? session) {
    return EmployeeProfile(
      personal: PersonalData(
        fullName: _identityName(session),
        email: _identityEmail(session),
        userId: session?.userId.trim() ?? '',
        nik: '',
        npwp: '',
        birthPlace: '',
        birthDate: null,
        gender: '',
        religion: '',
        bloodType: '',
      ),
      contact: ContactAddress(
        companyEmail: _identityEmail(session),
        personalEmail: '',
        phone: '',
        ktpAddress: '',
        domicileAddress: '',
      ),
      emergency: const EmergencyContact(
        name: '',
        phone: '',
        relationship: '',
        address: '',
      ),
      bankAccount: const BankAccount(
        bankName: '',
        accountNumber: '',
        accountHolderName: '',
      ),
      employment: const EmploymentData(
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

  void savePersonal(PersonalData personal) {
    state = state.copyWith(personal: personal);
  }

  void saveContact(ContactAddress contact) {
    state = state.copyWith(contact: contact);
  }

  void saveEmergency(EmergencyContact emergency) {
    state = state.copyWith(emergency: emergency);
  }

  void saveBankAccount(BankAccount bankAccount) {
    state = state.copyWith(bankAccount: bankAccount);
  }

  /// Applies the profile returned by `GET /api/profile/me`.
  ///
  /// [userId] guards against a response that arrives after the user switched
  /// accounts; the controller has already been reseeded in that case.
  void hydrate(EmployeeProfile profile, {required String userId}) {
    if (userId.trim() != _sessionUserId) return;
    state = profile;
  }
}
