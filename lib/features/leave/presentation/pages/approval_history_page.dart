import 'package:flutter/material.dart';

import '../../../approval/presentation/widgets/approval_widgets.dart';
import 'leave_approval_page.dart';

/// Deep-link target for `/approvals/history`.
///
/// The approver page now owns both tabs, so this route simply opens it with the
/// Riwayat tab selected.
class ApprovalHistoryPage extends StatelessWidget {
  const ApprovalHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const LeaveApprovalPage(initialTab: ApprovalTab.history);
  }
}
