import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../auth/auth_providers.dart';
import '../auth/presentation/state/auth_controller.dart';
import 'data/payslip_repository.dart';
import 'domain/entities/payslip.dart';

/// Result of re-entering the password before opening Slip Gaji.
enum PayslipPasswordResult { valid, invalid, unavailable }

typedef PayslipPasswordVerifier = Future<PayslipPasswordResult> Function(
  String password,
);

/// Verifies the password saved at login against the value typed on the payslip
/// gate. No network call is made.
final payslipPasswordVerifierProvider = Provider<PayslipPasswordVerifier>((
  ref,
) {
  final local = ref.watch(authLocalDataSourceProvider);
  return (password) async {
    final credentials = await local.readCredentials();
    if (credentials == null) return PayslipPasswordResult.unavailable;
    return credentials.password == password
        ? PayslipPasswordResult.valid
        : PayslipPasswordResult.invalid;
  };
});

/// Encrypted per-account payslip store.
final payslipRepositoryProvider = Provider<PayslipRepository>((ref) {
  // Rebuild when the account changes so each account reads its own database.
  ref.watch(currentSessionProvider.select((session) => session?.userId));
  return PayslipRepository(database: ref.watch(appDatabaseProvider));
});

/// Salary slips stored in the signed-in account's SQLite database.
final payslipsProvider = FutureProvider<List<Payslip>>((ref) {
  final me = ref.watch(
    currentSessionProvider.select((session) => session?.userId.trim() ?? ''),
  );
  if (me.isEmpty) return Future.value(const []);
  return ref.watch(payslipRepositoryProvider).all();
});

final payslipDetailProvider = FutureProvider.autoDispose
    .family<Payslip?, String>((ref, id) {
      final me = ref.watch(
        currentSessionProvider.select((session) => session?.userId.trim() ?? ''),
      );
      if (me.isEmpty) return Future.value(null);
      return ref.watch(payslipRepositoryProvider).findById(id);
    });
