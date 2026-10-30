import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/error/errors.dart';

DioException _error(DioExceptionType type, {int? statusCode}) {
  final options = RequestOptions(path: '/ADUser');
  return DioException(
    requestOptions: options,
    type: type,
    response: statusCode == null
        ? null
        : Response<void>(requestOptions: options, statusCode: statusCode),
  );
}

void main() {
  group('mapDioException', () {
    test('maps a 401 to an expired session', () {
      final failure = mapDioException(
        _error(DioExceptionType.badResponse, statusCode: 401),
      );
      expect(failure, isA<UnauthorizedFailure>());
    });

    test('maps 404 to not found', () {
      final failure = mapDioException(
        _error(DioExceptionType.badResponse, statusCode: 404),
      );
      expect(failure, isA<NotFoundFailure>());
    });

    test('keeps the status code for other server errors', () {
      final failure = mapDioException(
        _error(DioExceptionType.badResponse, statusCode: 500),
      );
      expect(failure, isA<ServerFailure>());
      expect((failure as ServerFailure).statusCode, 500);
    });

    test('maps connection errors to offline', () {
      final failure = mapDioException(_error(DioExceptionType.connectionError));
      expect(failure, isA<OfflineFailure>());
    });

    test('maps every timeout variant to a timeout failure', () {
      for (final type in [
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
        DioExceptionType.transformTimeout,
      ]) {
        expect(mapDioException(_error(type)), isA<TimeoutFailure>());
      }
    });

    test('never leaks the raw error into the user-facing message', () {
      expect(
        failureMessage(StateError('internal detail')),
        isNot(contains('internal detail')),
      );
    });
  });
}
