import 'package:dio/dio.dart';

import '../l10n/app_strings.dart';
import 'failure.dart';

/// Converts a transport error into a [Failure] the UI can render.
Failure mapDioException(DioException error) {
  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
      return const TimeoutFailure();
    case DioExceptionType.connectionError:
      return const OfflineFailure();
    case DioExceptionType.badCertificate:
      return const UnknownFailure(AppStrings.badCertificate);
    case DioExceptionType.cancel:
      return const UnknownFailure(AppStrings.requestCancelled);
    case DioExceptionType.badResponse:
      final status = error.response?.statusCode ?? 0;
      if (status == 401 || status == 403) {
        return const UnauthorizedFailure();
      }
      if (status == 404) {
        return const NotFoundFailure();
      }
      return ServerFailure(
        AppStrings.serverError(status),
        statusCode: status,
        cause: error,
      );
    case DioExceptionType.unknown:
      return const UnknownFailure(AppStrings.connectionFailed);
  }
}

/// Message to show for any error, without leaking stack traces to the UI.
String failureMessage(Object error) {
  if (error is Failure) return error.message;
  return AppStrings.unknown;
}
