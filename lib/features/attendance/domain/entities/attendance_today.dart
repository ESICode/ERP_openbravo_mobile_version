/// Today's clock-in/clock-out record returned by `/api/attendance/today`.
class AttendanceToday {
  const AttendanceToday({this.id = '', this.jamMasuk, this.jamKeluar});

  final String id;
  final DateTime? jamMasuk;
  final DateTime? jamKeluar;

  bool get hasClockIn => jamMasuk != null;

  bool get hasClockOut => jamKeluar != null;

  bool get isComplete => hasClockIn && hasClockOut;
}
