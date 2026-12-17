import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/error/failure.dart';
import '../../core/network/api_client.dart';
import '../../core/runtime/app_runtime.dart';
import '../auth/presentation/state/auth_controller.dart';
import 'data/datasources/profile_remote_datasource.dart';
import 'data/repositories/profile_repository_impl.dart';
import 'domain/entities/employee_profile.dart';
import 'domain/repositories/profile_repository.dart';
import 'presentation/state/profile_controller.dart';

/// Client for the middleware host.
///
/// The profile endpoint carries an absolute URL built from `API_BASE_URL`, so
/// this client only needs the shared interceptors.
final profileApiDioProvider = Provider<Dio>((ref) {
  final runtime = ref.watch(appRuntimeProvider);
  return buildDio(
    cookieJar: runtime.cookieJar,
    credentials: runtime.credentials,
    responseCache: ref.watch(responseCacheProvider),
    networkStatus: runtime.networkStatus,
    onUnauthorized: () =>
        ref.read(authControllerProvider.notifier).sessionExpired(),
  );
});

final profileRemoteDataSourceProvider = Provider<ProfileRemoteDataSource>(
  (ref) => ProfileRemoteDataSource(dio: ref.watch(profileApiDioProvider)),
);

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) =>
      ProfileRepositoryImpl(remote: ref.watch(profileRemoteDataSourceProvider)),
);

/// Loads `GET /api/profile/me` once per signed-in account.
///
/// The response fills the shared [profileControllerProvider], so the profile
/// pages, the identity card and the dashboard all read the same values. The
/// current profile is passed as the fallback so fields the endpoint does not
/// return (personal email, KTP address, emergency contact, work location) keep
/// their local values.
///
/// A different account rebuilds this provider (it watches the session) and
/// therefore refetches. Pull-to-refresh on Profil saya invalidates it.
///
/// Riverpod retries failed async providers by default. That would fire several
/// requests before the error reaches the screen and make **Coba lagi** look
/// ineffective, so retrying stays in the user's hands.
final profileLoadProvider = FutureProvider<EmployeeProfile>((ref) async {
  final session = ref.watch(currentSessionProvider);
  final local = ref.read(profileControllerProvider);
  final userId = session?.userId.trim() ?? '';
  if (userId.isEmpty) return local;

  final EmployeeProfile loaded;
  try {
    loaded = await ref
        .read(profileRepositoryProvider)
        .me(fallback: local)
        .timeout(const Duration(seconds: 25));
  } on TimeoutException {
    throw const TimeoutFailure();
  }

  if (!ref.mounted) return loaded;
  ref.read(profileControllerProvider.notifier).hydrate(loaded, userId: userId);
  return loaded;
}, retry: (_, _) => null);
