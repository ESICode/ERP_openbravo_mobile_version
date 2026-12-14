/// Local-only leave configuration.
///
/// The request list, delegates and attachments all come from the middleware.
/// The form still needs the list of leave types, which the API does not expose.
/// There is no balance endpoint yet, so the page shows a neutral placeholder
/// instead of a made-up number.
abstract final class LeaveFixtures {
  static const List<String> leaveTypes = [
    'Cuti tahunan',
    'Izin sakit',
    'Izin absen',
    'Cuti melahirkan',
    'Cuti menikah',
  ];
}
