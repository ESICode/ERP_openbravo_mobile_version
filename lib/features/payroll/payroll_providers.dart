import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_providers.dart';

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
