import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/error/failure.dart';
import '../../core/network/api_client.dart';
import '../../core/runtime/app_runtime.dart';
import '../auth/presentation/state/auth_controller.dart';
import 'data/datasources/announcement_remote_datasource.dart';
import 'data/repositories/announcement_repository_impl.dart';
import 'domain/entities/announcement.dart';
import 'domain/repositories/announcement_repository.dart';

/// Client for the middleware host.
final announcementApiDioProvider = Provider<Dio>((ref) {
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

final announcementRemoteDataSourceProvider =
    Provider<AnnouncementRemoteDataSource>(
      (ref) => AnnouncementRemoteDataSource(
        dio: ref.watch(announcementApiDioProvider),
      ),
    );

final announcementRepositoryProvider = Provider<AnnouncementRepository>(
  (ref) => AnnouncementRepositoryImpl(
    remote: ref.watch(announcementRemoteDataSourceProvider),
  ),
);

/// Active announcements shared by the dashboard and the list page.
///
/// Watching the account id rebuilds the provider after a different user signs
/// in, so the previous account's announcements are never shown.
final announcementsProvider = FutureProvider<List<Announcement>>((ref) {
  final me = ref.watch(
    currentSessionProvider.select((session) => session?.userId.trim() ?? ''),
  );
  if (me.isEmpty) return Future.value(const []);

  return ref
      .watch(announcementRepositoryProvider)
      .announcements()
      .then(_newestFirst)
      .timeout(
        const Duration(seconds: 25),
        onTimeout: () => throw const TimeoutFailure(),
      );
});

/// Newest publication first, so the dashboard shows the latest items.
List<Announcement> _newestFirst(List<Announcement> rows) {
  final sorted = [...rows];
  sorted.sort((a, b) {
    final aDate = a.primaryDate;
    final bDate = b.primaryDate;
    if (aDate == null && bDate == null) return 0;
    if (aDate == null) return 1;
    if (bDate == null) return -1;
    return bDate.compareTo(aDate);
  });
  return List.unmodifiable(sorted);
}

final announcementDetailProvider = FutureProvider.autoDispose
    .family<Announcement, String>((ref, id) {
      return ref.watch(announcementRepositoryProvider).detail(id);
    });
