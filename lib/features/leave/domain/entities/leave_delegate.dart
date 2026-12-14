/// A colleague offered as a delegate in the leave form
/// (`GET /api/leave/delegates`).
class LeaveDelegate {
  const LeaveDelegate({required this.id, required this.name});

  /// Openbravo `adUserId`, sent back as `delegateUserId` on submit.
  final String id;

  final String name;
}
