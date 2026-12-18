import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_strings.dart';
import '../../features/activity/domain/entities/activity_task.dart';
import '../../features/activity/presentation/pages/activity_create_page.dart';
import '../../features/activity/presentation/pages/activity_detail_page.dart';
import '../../features/activity/presentation/pages/activity_page.dart';
import '../../features/activity/presentation/pages/activity_task_create_page.dart';
import '../../features/activity/presentation/pages/activity_task_detail_page.dart';
import '../../features/announcements/presentation/pages/announcement_detail_page.dart';
import '../../features/announcements/presentation/pages/announcements_page.dart';
import '../../features/approval/domain/entities/pending_attendance_approval.dart';
import '../../features/approval/domain/entities/pending_overtime_approval.dart';
import '../../features/approval/presentation/pages/approval_detail_args.dart'
    as approval_args;
import '../../features/approval/presentation/pages/approval_hub_page.dart';
import '../../features/approval/presentation/pages/attendance_approval_detail_page.dart';
import '../../features/approval/presentation/pages/attendance_approval_page.dart';
import '../../features/approval/presentation/pages/medical_claim_approval_page.dart';
import '../../features/approval/presentation/pages/overtime_approval_detail_page.dart';
import '../../features/approval/presentation/pages/overtime_approval_page.dart';
import '../../features/approval/presentation/pages/reimbursement_approval_page.dart';
import '../../features/attendance/domain/entities/attendance_clock.dart';
import '../../features/attendance/presentation/pages/attendance_clock_page.dart';
import '../../features/attendance/presentation/pages/attendance_create_page.dart';
import '../../features/attendance/presentation/pages/attendance_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/state/auth_controller.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/downloads/presentation/pages/downloads_page.dart';
import '../../features/leave/domain/entities/pending_leave_approval.dart';
import '../../features/leave/presentation/pages/approval_detail_args.dart';
import '../../features/leave/presentation/pages/leave_approval_detail_page.dart';
import '../../features/leave/presentation/pages/leave_approval_page.dart';
import '../../features/leave/presentation/pages/leave_create_page.dart';
import '../../features/leave/presentation/pages/leave_detail_page.dart';
import '../../features/leave/presentation/pages/leave_request_page.dart';
import '../../features/medical_claim/presentation/pages/medical_claim_create_page.dart';
import '../../features/medical_claim/presentation/pages/medical_claim_detail_page.dart';
import '../../features/medical_claim/presentation/pages/medical_claim_page.dart';
import '../../features/more/presentation/pages/more_page.dart';
import '../../features/opportunity/domain/entities/opportunity.dart';
import '../../features/opportunity/domain/entities/opportunity_task.dart';
import '../../features/opportunity/presentation/pages/opportunity_contact_create_page.dart';
import '../../features/opportunity/presentation/pages/opportunity_create_page.dart';
import '../../features/opportunity/presentation/pages/opportunity_detail_page.dart';
import '../../features/opportunity/presentation/pages/opportunity_history_page.dart';
import '../../features/opportunity/presentation/pages/opportunity_partner_create_page.dart';
import '../../features/opportunity/presentation/pages/opportunity_task_create_page.dart';
import '../../features/opportunity/presentation/pages/opportunity_task_detail_page.dart';
import '../../features/overtime/presentation/pages/overtime_create_page.dart';
import '../../features/overtime/presentation/pages/overtime_detail_page.dart';
import '../../features/overtime/presentation/pages/overtime_page.dart';
import '../../features/payroll/presentation/pages/payslip_detail_page.dart';
import '../../features/payroll/presentation/pages/payslip_page.dart';
import '../../features/procurement/domain/entities/purchase_request.dart';
import '../../features/procurement/presentation/pages/product_picker_page.dart';
import '../../features/procurement/presentation/pages/purchase_date_picker_page.dart';
import '../../features/procurement/presentation/pages/purchase_order_detail_page.dart';
import '../../features/procurement/presentation/pages/purchase_order_page.dart';
import '../../features/procurement/presentation/pages/purchase_request_detail_page.dart';
import '../../features/procurement/presentation/pages/purchase_request_form_page.dart';
import '../../features/procurement/presentation/pages/purchase_request_page.dart';
import '../../features/profile/presentation/pages/bank_account_page.dart';
import '../../features/profile/presentation/pages/contact_address_page.dart';
import '../../features/profile/presentation/pages/emergency_contact_page.dart';
import '../../features/profile/presentation/pages/employment_data_page.dart';
import '../../features/profile/presentation/pages/personal_data_page.dart';
import '../../features/profile/presentation/pages/personal_info_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/reimbursement/presentation/pages/reimbursement_create_page.dart';
import '../../features/reimbursement/presentation/pages/reimbursement_detail_page.dart';
import '../../features/reimbursement/presentation/pages/reimbursement_page.dart';
import '../pages/splash_page.dart';
import 'routes.dart';

/// Bridges Riverpod auth state to `GoRouter.refreshListenable`.
class _RouterRefresh extends ChangeNotifier {
  void notify() => notifyListeners();
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh();
  ref.onDispose(refresh.dispose);
  ref.listen(authControllerProvider, (_, _) => refresh.notify());

  return GoRouter(
    // Lets Flutter persist and restore the navigation stack across process
    // death, so the user returns to the page they left.
    restorationScopeId: 'router',
    initialLocation: Routes.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final location = state.matchedLocation;
      final onLogin = location == Routes.login;
      final onSplash = location == Routes.splash;
      // The Downloads page is local-only, so a notification tap may open it
      // before the restored session resolves. It must not be bounced.
      final onDownloads = location == Routes.downloads;

      // Still resolving the restored session.
      if (auth.isLoading && !auth.hasValue) {
        // Stay put on the splash or login; only unknown routes bounce.
        return (onSplash || onLogin || onDownloads) ? null : Routes.splash;
      }

      final authenticated = auth.value != null;
      if (!authenticated) {
        // Login and the local Downloads page are the only public routes.
        return (onLogin || onDownloads) ? null : Routes.login;
      }

      // A signed-in user belongs on the dashboard. This also sends a fresh
      // sign-in straight there: there is no hand-off screen.
      return (onSplash || onLogin) ? Routes.dashboard : null;
    },
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const SplashPage()),
      GoRoute(path: Routes.login, builder: (_, _) => const LoginPage()),
      GoRoute(path: Routes.downloads, builder: (_, _) => const DownloadsPage()),
      GoRoute(
        path: Routes.dashboard,
        builder: (_, _) => const DashboardPage(),
        routes: [
          GoRoute(
            path: Routes.clockSegment,
            builder: (_, state) {
              final type =
                  state.uri.queryParameters['type']?.toUpperCase() == 'OUT'
                  ? AttendanceClockType.clockOut
                  : AttendanceClockType.clockIn;
              return AttendanceClockPage(type: type);
            },
          ),
          GoRoute(
            path: Routes.moreSegment,
            builder: (_, _) => const MorePage(),
          ),
          GoRoute(
            path: Routes.leaveRequestSegment,
            builder: (_, _) => const LeaveRequestPage(),
            routes: [
              GoRoute(
                path: Routes.leaveCreateSegment,
                builder: (_, _) => const LeaveCreatePage(),
              ),
              GoRoute(
                path: Routes.leaveDetailSegment,
                builder: (_, state) =>
                    LeaveDetailPage(id: state.pathParameters['id'] ?? ''),
              ),
            ],
          ),
          GoRoute(
            path: Routes.opportunitySegment,
            builder: (_, _) => const OpportunityHistoryPage(),
            routes: [
              GoRoute(
                path: Routes.opportunityCreateSegment,
                builder: (_, _) => const OpportunityCreatePage(),
                routes: [
                  GoRoute(
                    path: Routes.opportunityPartnerCreateSegment,
                    builder: (_, _) => const OpportunityPartnerCreatePage(),
                  ),
                  GoRoute(
                    path: Routes.opportunityContactCreateSegment,
                    builder: (_, state) {
                      final extra = state.extra;
                      return OpportunityContactCreatePage(
                        initialPartner: extra is String ? extra : null,
                      );
                    },
                  ),
                ],
              ),
              GoRoute(
                path: Routes.opportunityDetailSegment,
                builder: (_, state) =>
                    OpportunityDetailPage(id: state.pathParameters['id'] ?? ''),
                routes: [
                  GoRoute(
                    path: Routes.opportunityEditSegment,
                    redirect: (_, state) {
                      final extra = state.extra;
                      if (extra is Opportunity) return null;
                      return Routes.opportunityDetailPath(
                        state.pathParameters['id'] ?? '',
                      );
                    },
                    builder: (_, state) => OpportunityCreatePage(
                      initialOpportunity: state.extra! as Opportunity,
                    ),
                  ),
                  GoRoute(
                    path: Routes.opportunityTaskCreateSegment,
                    builder: (_, state) => OpportunityTaskCreatePage(
                      opportunityId: state.pathParameters['id'] ?? '',
                    ),
                  ),
                  GoRoute(
                    path: Routes.opportunityTaskDetailSegment,
                    builder: (_, state) {
                      final extra = state.extra;
                      return OpportunityTaskDetailPage(
                        opportunityId: state.pathParameters['id'] ?? '',
                        taskId: state.pathParameters['taskId'] ?? '',
                        preview: extra is OpportunityTask ? extra : null,
                      );
                    },
                  ),
                  GoRoute(
                    path: Routes.opportunityTaskEditSegment,
                    redirect: (_, state) {
                      final extra = state.extra;
                      if (extra is OpportunityTask) return null;
                      return Routes.opportunityDetailPath(
                        state.pathParameters['id'] ?? '',
                      );
                    },
                    builder: (_, state) => OpportunityTaskCreatePage(
                      opportunityId: state.pathParameters['id'] ?? '',
                      initialTask: state.extra! as OpportunityTask,
                    ),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: Routes.purchaseRequestSegment,
            builder: (_, _) => const PurchaseRequestPage(),
            routes: [
              GoRoute(
                path: Routes.purchaseRequestCreateSegment,
                builder: (_, _) => const PurchaseRequestFormPage(),
              ),
              GoRoute(
                path: Routes.purchaseRequestProductsSegment,
                builder: (_, state) => ProductPickerPage(
                  initialProductId: state.extra is String
                      ? state.extra! as String
                      : null,
                ),
              ),
              GoRoute(
                path: Routes.purchaseRequestDateSegment,
                builder: (_, state) => PurchaseDatePickerPage(
                  initialDate: state.extra is DateTime
                      ? state.extra! as DateTime
                      : null,
                ),
              ),
              GoRoute(
                path: Routes.purchaseRequestDetailSegment,
                builder: (_, state) => PurchaseRequestDetailPage(
                  id: state.pathParameters['id'] ?? '',
                ),
                routes: [
                  GoRoute(
                    path: Routes.purchaseRequestEditSegment,
                    redirect: (_, state) {
                      final extra = state.extra;
                      if (extra is PurchaseRequest) return null;
                      return Routes.purchaseRequestDetailPath(
                        state.pathParameters['id'] ?? '',
                      );
                    },
                    builder: (_, state) => PurchaseRequestFormPage(
                      initialRequest: state.extra! as PurchaseRequest,
                    ),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: Routes.purchaseOrderSegment,
            builder: (_, _) => const PurchaseOrderPage(),
            routes: [
              GoRoute(
                path: Routes.purchaseOrderDetailSegment,
                builder: (_, state) => PurchaseOrderDetailPage(
                  id: state.pathParameters['id'] ?? '',
                ),
              ),
            ],
          ),
          GoRoute(
            path: Routes.payslipSegment,
            builder: (_, _) => const PayslipPage(),
            routes: [
              GoRoute(
                path: Routes.payslipDetailSegment,
                builder: (_, state) =>
                    PayslipDetailPage(id: state.pathParameters['id'] ?? ''),
              ),
            ],
          ),
          GoRoute(
            path: Routes.medicalClaimSegment,
            builder: (_, _) => const MedicalClaimPage(),
            routes: [
              GoRoute(
                path: Routes.medicalClaimCreateSegment,
                builder: (_, _) => const MedicalClaimCreatePage(),
              ),
              GoRoute(
                path: Routes.medicalClaimDetailSegment,
                builder: (_, state) {
                  final query = state.uri.queryParameters;
                  return MedicalClaimDetailPage(
                    id: state.pathParameters['id'] ?? '',
                    approvalMode: query['mode'] == 'approval',
                    readOnly: query['readOnly'] == '1',
                  );
                },
              ),
            ],
          ),
          GoRoute(
            path: Routes.reimbursementSegment,
            builder: (_, _) => const ReimbursementPage(),
            routes: [
              GoRoute(
                path: Routes.reimbursementCreateSegment,
                builder: (_, _) => const ReimbursementCreatePage(),
              ),
              GoRoute(
                path: Routes.reimbursementDetailSegment,
                builder: (_, state) {
                  final query = state.uri.queryParameters;
                  return ReimbursementDetailPage(
                    id: state.pathParameters['id'] ?? '',
                    approvalMode: query['mode'] == 'approval',
                    readOnly: query['readOnly'] == '1',
                  );
                },
              ),
            ],
          ),
          GoRoute(
            path: Routes.overtimeSegment,
            builder: (_, _) => const OvertimePage(),
            routes: [
              GoRoute(
                path: Routes.overtimeCreateSegment,
                builder: (_, _) => const OvertimeCreatePage(),
              ),
              GoRoute(
                path: Routes.overtimeDetailSegment,
                builder: (_, state) =>
                    OvertimeDetailPage(id: state.pathParameters['id'] ?? ''),
              ),
            ],
          ),
          GoRoute(
            path: Routes.attendanceSegment,
            builder: (_, _) => const AttendancePage(),
            routes: [
              GoRoute(
                path: Routes.attendanceCreateSegment,
                builder: (_, _) => const AttendanceCreatePage(),
              ),
            ],
          ),
          GoRoute(
            path: Routes.activitySegment,
            builder: (_, _) => const ActivityPage(),
            routes: [
              GoRoute(
                path: Routes.activityCreateSegment,
                builder: (_, _) => const ActivityCreatePage(),
              ),
              GoRoute(
                path: Routes.activityDetailSegment,
                builder: (_, state) =>
                    ActivityDetailPage(id: state.pathParameters['id'] ?? ''),
                routes: [
                  GoRoute(
                    path: Routes.activityTaskCreateSegment,
                    builder: (_, state) => ActivityTaskCreatePage(
                      activityId: state.pathParameters['id'] ?? '',
                    ),
                  ),
                  GoRoute(
                    path: Routes.activityTaskDetailSegment,
                    builder: (_, state) {
                      final extra = state.extra;
                      return ActivityTaskDetailPage(
                        activityId: state.pathParameters['id'] ?? '',
                        taskId: state.pathParameters['taskId'] ?? '',
                        preview: extra is ActivityTask ? extra : null,
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: Routes.announcementsSegment,
            builder: (_, _) => const AnnouncementsPage(),
            routes: [
              GoRoute(
                path: Routes.announcementDetailSegment,
                builder: (_, state) => AnnouncementDetailPage(
                  id: state.pathParameters['id'] ?? '',
                ),
              ),
            ],
          ),
          GoRoute(
            path: Routes.approvalsSegment,
            builder: (_, _) => const ApprovalHubPage(),
            routes: [
              GoRoute(
                path: Routes.approvalsHistorySegment,
                redirect: (_, _) => Routes.approvalLeave,
              ),
              GoRoute(
                path: Routes.approvalLeaveSegment,
                builder: (_, _) => const LeaveApprovalPage(),
                routes: [
                  GoRoute(
                    path: Routes.approvalLeaveDetailSegment,
                    builder: (_, state) {
                      final extra = state.extra;
                      final args = switch (extra) {
                        ApprovalDetailArgs value => value,
                        PendingLeaveApproval value => ApprovalDetailArgs(
                          preview: value,
                        ),
                        _ => const ApprovalDetailArgs(),
                      };
                      return LeaveApprovalDetailPage(
                        documentId: state.pathParameters['id'] ?? '',
                        preview: args.preview,
                        readOnly: args.readOnly,
                      );
                    },
                  ),
                ],
              ),
              GoRoute(
                path: Routes.approvalOvertimeSegment,
                builder: (_, _) => const OvertimeApprovalPage(),
                routes: [
                  GoRoute(
                    path: Routes.approvalOvertimeDetailSegment,
                    builder: (_, state) {
                      final extra = state.extra;
                      final args = switch (extra) {
                        approval_args.OvertimeApprovalDetailArgs value => value,
                        PendingOvertimeApproval value =>
                          approval_args.OvertimeApprovalDetailArgs(
                            preview: value,
                          ),
                        _ => const approval_args.OvertimeApprovalDetailArgs(),
                      };
                      return OvertimeApprovalDetailPage(
                        documentId: state.pathParameters['id'] ?? '',
                        preview: args.preview,
                        readOnly: args.readOnly,
                      );
                    },
                  ),
                ],
              ),
              GoRoute(
                path: Routes.approvalAttendanceSegment,
                builder: (_, _) => const AttendanceApprovalPage(),
                routes: [
                  GoRoute(
                    path: Routes.approvalAttendanceDetailSegment,
                    builder: (_, state) {
                      final extra = state.extra;
                      final args = switch (extra) {
                        approval_args.AttendanceApprovalDetailArgs value =>
                          value,
                        PendingAttendanceApproval value =>
                          approval_args.AttendanceApprovalDetailArgs(
                            preview: value,
                          ),
                        _ => const approval_args.AttendanceApprovalDetailArgs(),
                      };
                      return AttendanceApprovalDetailPage(
                        documentId: state.pathParameters['id'] ?? '',
                        preview: args.preview,
                        readOnly: args.readOnly,
                      );
                    },
                  ),
                ],
              ),
              GoRoute(
                path: Routes.approvalMedicalClaimSegment,
                builder: (_, _) => const MedicalClaimApprovalPage(),
                routes: [
                  GoRoute(
                    path: Routes.approvalMedicalClaimDetailSegment,
                    builder: (_, state) => MedicalClaimDetailPage(
                      id: state.pathParameters['id'] ?? '',
                      approvalMode: true,
                    ),
                  ),
                ],
              ),
              GoRoute(
                path: Routes.approvalReimbursementSegment,
                builder: (_, _) => const ReimbursementApprovalPage(),
                routes: [
                  GoRoute(
                    path: Routes.approvalReimbursementDetailSegment,
                    builder: (_, state) => ReimbursementDetailPage(
                      id: state.pathParameters['id'] ?? '',
                      approvalMode: true,
                    ),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: Routes.profileSegment,
            builder: (_, _) => const ProfilePage(),
            routes: [
              GoRoute(
                path: Routes.bankAccountSegment,
                builder: (_, _) => const BankAccountPage(),
              ),
              GoRoute(
                path: Routes.employmentSegment,
                builder: (_, _) => const EmploymentDataPage(),
              ),
              GoRoute(
                path: Routes.personalInfoSegment,
                builder: (_, _) => const PersonalInfoPage(),
                routes: [
                  GoRoute(
                    path: Routes.personalDataSegment,
                    builder: (_, _) => const PersonalDataPage(),
                  ),
                  GoRoute(
                    path: Routes.contactAddressSegment,
                    builder: (_, _) => const ContactAddressPage(),
                  ),
                  GoRoute(
                    path: Routes.emergencyContactSegment,
                    builder: (_, _) => const EmergencyContactPage(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      // Restored stacks from earlier builds may still point here.
      GoRoute(
        path: Routes.legacyConnecting,
        redirect: (_, _) => Routes.dashboard,
      ),
      GoRoute(
        path: Routes.legacySettings,
        redirect: (_, _) => Routes.dashboard,
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text(AppStrings.pageNotFound)),
      body: Center(child: Text(state.uri.toString())),
    ),
  );
});
