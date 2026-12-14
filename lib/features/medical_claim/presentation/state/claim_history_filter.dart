import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/medical_claim.dart';

/// Month and status filters shared by the employee claim history pages.
///
/// Keeping the filter in a notifier lets the create pages reset it as soon as a
/// claim is saved, without relying on the navigation result.
class ClaimHistoryFilter {
  const ClaimHistoryFilter({required this.month, this.status});

  final DateTime month;
  final MedicalClaimStatus? status;
}

class ClaimHistoryFilterController extends Notifier<ClaimHistoryFilter> {
  @override
  ClaimHistoryFilter build() => ClaimHistoryFilter(month: _currentMonth);

  static DateTime get _currentMonth {
    final now = DateTime.now();
    return DateTime(now.year, now.month);
  }

  void setMonth(DateTime month) {
    final normalized = DateTime(month.year, month.month);
    if (state.month.year == normalized.year &&
        state.month.month == normalized.month &&
        state.status == null) {
      return;
    }
    // Changing the month clears the status filter, matching the picker flow.
    state = ClaimHistoryFilter(month: normalized);
  }

  void setStatus(MedicalClaimStatus? status) {
    if (state.status == status) return;
    state = ClaimHistoryFilter(month: state.month, status: status);
  }

  /// Fresh page entry or a successful add: today's month and every status.
  void resetToCurrentMonth() {
    final month = _currentMonth;
    if (state.month.year == month.year &&
        state.month.month == month.month &&
        state.status == null) {
      return;
    }
    state = ClaimHistoryFilter(month: month);
  }
}
