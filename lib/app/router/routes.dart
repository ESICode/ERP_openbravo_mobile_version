abstract final class Routes {
  static const String splash = '/splash';
  static const String login = '/login';

  /// Signed-in root: the dashboard.
  static const String dashboard = '/';

  /// Dashboard → selfie clock-in/clock-out page.
  static const String clockSegment = 'clock';
  static const String clock = '/$clockSegment';
  static const String clockIn = '$clock?type=IN';
  static const String clockOut = '$clock?type=OUT';
  static String clockPath(String type) => '$clock?type=$type';

  /// Dashboard → all-module hub.
  static const String moreSegment = 'more';
  static const String more = '/$moreSegment';

  /// Dashboard → Pengajuan cuti.
  static const String leaveRequestSegment = 'leave';
  static const String leaveRequest = '/leave';

  /// Pengajuan cuti → Ajukan cuti.
  static const String leaveCreateSegment = 'create';
  static const String leaveCreate = '$leaveRequest/$leaveCreateSegment';

  /// Pengajuan cuti → Detail pengajuan cuti.
  static const String leaveDetailSegment = ':id';
  static String leaveDetailPath(String id) => '$leaveRequest/$id';

  /// Dashboard → Peluang (riwayat peluang).
  static const String opportunitySegment = 'opportunity';
  static const String opportunity = '/$opportunitySegment';

  /// Riwayat peluang → Tambah peluang.
  static const String opportunityCreateSegment = 'create';
  static const String opportunityCreate =
      '$opportunity/$opportunityCreateSegment';

  /// Tambah peluang → Pelanggan baru.
  static const String opportunityPartnerCreateSegment = 'partner/create';
  static const String opportunityPartnerCreate =
      '$opportunityCreate/$opportunityPartnerCreateSegment';

  /// Tambah peluang → Kontak baru.
  static const String opportunityContactCreateSegment = 'contact/create';
  static const String opportunityContactCreate =
      '$opportunityCreate/$opportunityContactCreateSegment';

  /// Riwayat peluang → Detail peluang.
  static const String opportunityDetailSegment = ':id';
  static String opportunityDetailPath(String id) =>
      '$opportunity/${Uri.encodeComponent(id)}';

  /// Detail peluang → Ubah peluang.
  static const String opportunityEditSegment = 'edit';
  static String opportunityEditPath(String id) =>
      '${opportunityDetailPath(id)}/$opportunityEditSegment';

  /// Detail peluang → Tambah task.
  static const String opportunityTaskCreateSegment = 'tasks/create';
  static String opportunityTaskCreatePath(String opportunityId) =>
      '${opportunityDetailPath(opportunityId)}/$opportunityTaskCreateSegment';

  /// Detail peluang → Detail task.
  static const String opportunityTaskDetailSegment = 'tasks/:taskId';
  static String opportunityTaskDetailPath(
    String opportunityId,
    String taskId,
  ) =>
      '${opportunityDetailPath(opportunityId)}/tasks/'
      '${Uri.encodeComponent(taskId)}';

  /// Detail peluang → Ubah task.
  static const String opportunityTaskEditSegment = 'tasks/:taskId/edit';
  static String opportunityTaskEditPath(String opportunityId, String taskId) =>
      '${opportunityTaskDetailPath(opportunityId, taskId)}/edit';

  /// Dashboard → Purchase Request (local encrypted CRUD until its API exists).
  static const String purchaseRequestSegment = 'purchase-request';
  static const String purchaseRequest = '/$purchaseRequestSegment';

  /// Purchase Request → Buat permintaan.
  static const String purchaseRequestCreateSegment = 'create';
  static const String purchaseRequestCreate =
      '$purchaseRequest/$purchaseRequestCreateSegment';

  /// Purchase Request form → Pilih produk.
  static const String purchaseRequestProductsSegment = 'products';
  static const String purchaseRequestProducts =
      '$purchaseRequest/$purchaseRequestProductsSegment';

  /// Purchase Request form → Pilih tanggal.
  static const String purchaseRequestDateSegment = 'date';
  static const String purchaseRequestDate =
      '$purchaseRequest/$purchaseRequestDateSegment';

  /// Purchase Request → Detail permintaan.
  static const String purchaseRequestDetailSegment = ':id';
  static String purchaseRequestDetailPath(String id) =>
      '$purchaseRequest/${Uri.encodeComponent(id)}';

  /// Detail Purchase Request → Ubah permintaan.
  static const String purchaseRequestEditSegment = 'edit';
  static String purchaseRequestEditPath(String id) =>
      '${purchaseRequestDetailPath(id)}/$purchaseRequestEditSegment';

  /// Dashboard → Purchase Order (read-only, managed in ESI ERP).
  static const String purchaseOrderSegment = 'purchase-order';
  static const String purchaseOrder = '/$purchaseOrderSegment';

  /// Purchase Order → Detail pesanan.
  static const String purchaseOrderDetailSegment = ':id';
  static String purchaseOrderDetailPath(String id) =>
      '$purchaseOrder/${Uri.encodeComponent(id)}';

  /// Dashboard → Presensi manual.
  static const String attendanceSegment = 'attendance';
  static const String attendance = '/attendance';

  /// Presensi manual → Buat pengajuan.
  static const String attendanceCreateSegment = 'create';
  static const String attendanceCreate = '$attendance/$attendanceCreateSegment';

  /// Dashboard → Persetujuan hub.
  static const String approvalsSegment = 'approvals';
  static const String approvals = '/approvals';

  /// Legacy deep link: `/approvals/history` now opens the leave queue, which
  /// owns the Riwayat tab.
  static const String approvalsHistorySegment = 'history';
  static const String approvalsHistory = '$approvals/$approvalsHistorySegment';

  /// Hub → Persetujuan cuti.
  static const String approvalLeaveSegment = 'leave';
  static const String approvalLeave = '$approvals/$approvalLeaveSegment';
  static const String approvalLeaveDetailSegment = ':id';
  static String approvalLeaveDetailPath(String documentId) =>
      '$approvalLeave/$documentId';

  /// Hub → Persetujuan lembur.
  static const String approvalOvertimeSegment = 'overtime';
  static const String approvalOvertime = '$approvals/$approvalOvertimeSegment';
  static const String approvalOvertimeDetailSegment = ':id';
  static String approvalOvertimeDetailPath(String documentId) =>
      '$approvalOvertime/$documentId';

  /// Hub → Persetujuan absen.
  static const String approvalAttendanceSegment = 'attendance';
  static const String approvalAttendance =
      '$approvals/$approvalAttendanceSegment';
  static const String approvalAttendanceDetailSegment = ':id';
  static String approvalAttendanceDetailPath(String documentId) =>
      '$approvalAttendance/$documentId';

  /// Hub → Persetujuan Medical Claim.
  static const String approvalMedicalClaimSegment = 'medical-claim';
  static const String approvalMedicalClaim =
      '$approvals/$approvalMedicalClaimSegment';
  static const String approvalMedicalClaimDetailSegment = ':id';
  static String approvalMedicalClaimDetailPath(String id) =>
      '$approvalMedicalClaim/$id';

  /// Hub → Persetujuan Reimbursement Claim.
  static const String approvalReimbursementSegment = 'reimbursement';
  static const String approvalReimbursement =
      '$approvals/$approvalReimbursementSegment';
  static const String approvalReimbursementDetailSegment = ':id';
  static String approvalReimbursementDetailPath(String id) =>
      '$approvalReimbursement/$id';

  /// Dashboard → Aktivitas.
  static const String activitySegment = 'activity';
  static const String activity = '/activity';

  /// Aktivitas → Buat aktivitas.
  static const String activityCreateSegment = 'create';
  static const String activityCreate = '$activity/$activityCreateSegment';

  /// Aktivitas → Detail aktivitas.
  static const String activityDetailSegment = ':id';
  static String activityDetailPath(String id) => '$activity/$id';

  /// Detail aktivitas → Tambah task.
  static const String activityTaskCreateSegment = 'tasks/create';
  static String activityTaskCreatePath(String activityId) =>
      '$activity/$activityId/$activityTaskCreateSegment';

  /// Detail aktivitas → Detail task.
  static const String activityTaskDetailSegment = 'tasks/:taskId';
  static String activityTaskDetailPath(String activityId, String taskId) =>
      '$activity/$activityId/tasks/${Uri.encodeComponent(taskId)}';

  /// Dashboard → Pengumuman.
  static const String announcementsSegment = 'announcements';
  static const String announcements = '/announcements';

  /// Pengumuman → Detail pengumuman.
  static const String announcementDetailSegment = ':id';
  static String announcementDetailPath(String id) => '$announcements/$id';

  /// Dashboard → Slip gaji.
  static const String payslipSegment = 'payslip';
  static const String payslip = '/payslip';

  /// Slip gaji → Detail slip gaji.
  static const String payslipDetailSegment = ':id';
  static String payslipDetailPath(String id) => '$payslip/$id';

  /// Dashboard → Medical Claim (local-only until its API is available).
  static const String medicalClaimSegment = 'medical-claim';
  static const String medicalClaim = '/medical-claim';

  /// Medical Claim → Ajukan klaim.
  static const String medicalClaimCreateSegment = 'create';
  static const String medicalClaimCreate =
      '$medicalClaim/$medicalClaimCreateSegment';

  /// Medical Claim → Detail klaim.
  static const String medicalClaimDetailSegment = ':id';
  static String medicalClaimDetailPath(String id) => '$medicalClaim/$id';

  /// Dashboard → Reimbursement Claim (local-only).
  static const String reimbursementSegment = 'reimbursement';
  static const String reimbursement = '/reimbursement';

  /// Reimbursement → Ajukan reimbursement.
  static const String reimbursementCreateSegment = 'create';
  static const String reimbursementCreate =
      '$reimbursement/$reimbursementCreateSegment';

  /// Reimbursement → Detail pengajuan.
  static const String reimbursementDetailSegment = ':id';
  static String reimbursementDetailPath(String id) => '$reimbursement/$id';

  /// Dashboard → Lembur.
  static const String overtimeSegment = 'overtime';
  static const String overtime = '/overtime';

  /// Lembur → Ajukan lembur.
  static const String overtimeCreateSegment = 'create';
  static const String overtimeCreate = '$overtime/$overtimeCreateSegment';

  /// Lembur → Detail pengajuan lembur.
  static const String overtimeDetailSegment = ':id';
  static String overtimeDetailPath(String id) => '$overtime/$id';

  /// Pushed over the dashboard, so back returns to it.
  static const String profileSegment = 'profile';
  static const String profile = '/profile';

  /// Top-level: it is local-only, so a notification tap can open it before the
  /// restored session finishes loading.
  static const String downloads = '/downloads';

  /// Profil saya → Rekening bank.
  static const String bankAccountSegment = 'bank';
  static const String bankAccount = '$profile/$bankAccountSegment';

  /// Profil saya → Data kepegawaian.
  static const String employmentSegment = 'employment';
  static const String employment = '$profile/$employmentSegment';

  /// Profil saya → Informasi pribadi hub and its three forms.
  static const String personalInfoSegment = 'personal';
  static const String personalInfo = '$profile/$personalInfoSegment';
  static const String personalDataSegment = 'data';
  static const String personalData = '$personalInfo/$personalDataSegment';
  static const String contactAddressSegment = 'contact';
  static const String contactAddress = '$personalInfo/$contactAddressSegment';
  static const String emergencyContactSegment = 'emergency';
  static const String emergencyContact =
      '$personalInfo/$emergencyContactSegment';

  /// Routes from earlier builds that no longer exist as pages.
  static const String legacyConnecting = '/connecting';
  static const String legacySettings = '/settings';
}
