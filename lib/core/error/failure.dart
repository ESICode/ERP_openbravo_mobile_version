import '../l10n/app_strings.dart';

/// Domain-level failure.
///
/// Deliberately free of Flutter and Dio imports so the domain layer can throw
/// and catch it without leaking infrastructure details. The messages are
/// Indonesian because they are shown directly to the user.
sealed class Failure implements Exception {
  const Failure(this.message, {this.cause});

  /// Human-readable sentence, safe to show in the UI.
  final String message;

  /// Original error, for logging only. Never shown to the user.
  final Object? cause;

  @override
  String toString() => '$runtimeType: $message';
}

/// Dart forbids mixing optional positional and named parameters, so failures
/// that carry a default message keep [cause] out of their constructor.
final class OfflineFailure extends Failure {
  const OfflineFailure([super.message = AppStrings.offline]);
}

final class TimeoutFailure extends Failure {
  const TimeoutFailure([super.message = AppStrings.timeout]);
}

final class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure([super.message = AppStrings.sessionExpired]);
}

final class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message = AppStrings.notFound]);
}

final class ServerFailure extends Failure {
  const ServerFailure(super.message, {this.statusCode, super.cause});

  final int? statusCode;
}

final class CacheFailure extends Failure {
  const CacheFailure([super.message = AppStrings.cacheUnreadable]);
}

final class UnknownFailure extends Failure {
  const UnknownFailure([super.message = AppStrings.unknown]);
}
