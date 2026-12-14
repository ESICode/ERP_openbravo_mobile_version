/// Whether the dashboard action records a clock-in or a clock-out.
enum AttendanceClockType { clockIn, clockOut }

extension AttendanceClockTypeX on AttendanceClockType {
  /// Value expected by `POST /api/attendance/clock`.
  String get apiValue => switch (this) {
    AttendanceClockType.clockIn => 'IN',
    AttendanceClockType.clockOut => 'OUT',
  };

  /// Heading shown on the selfie page.
  String get title => switch (this) {
    AttendanceClockType.clockIn => 'Clock In',
    AttendanceClockType.clockOut => 'Clock Out',
  };
}

/// Successful clock submission plus any clock times echoed by the middleware.
class AttendanceClockResult {
  const AttendanceClockResult({
    required this.message,
    required this.type,
    this.clockIn,
    this.clockOut,
  });

  final String message;

  /// The clock action that produced this result.
  ///
  /// The selfie page lets the user switch between clock-in and clock-out, so
  /// the dashboard cannot rely on the action it originally opened.
  final AttendanceClockType type;
  final DateTime? clockIn;
  final DateTime? clockOut;
}
