/// Indonesian copy used across the app.
///
/// Kept in one pure-Dart file (no code generation) so the screens stay
/// declarative and error messages can reuse the same wording. If the app ever
/// needs more than one language, this can move behind `gen_l10n` without
/// changing the screens' structure.
abstract final class AppStrings {
  // Shared
  static const String appTitle = 'ESI ERP';
  static const String account = 'Akun';
  static const String cancel = 'Batal';
  static const String close = 'Tutup';
  static const String exit = 'Keluar';
  static const String tryAgain = 'Coba lagi';
  static const String pageNotFound = 'Halaman tidak ditemukan';
  static const String menu = 'Menu';
  static const String notifications = 'Notifikasi';

  // Login
  static const String loginSubtitle = 'Masuk dengan akun ERP Anda';
  static const String usernameLabel = 'Username';
  static const String passwordLabel = 'Password';
  static const String usernameHint = 'Masukkan Username';
  static const String passwordHint = 'Masukkan Password';
  static const String tagline = 'Satu akun. Semua terhubung.';
  static const String languageCode = 'ID';
  static const String username = 'Nama pengguna';
  static const String password = 'Kata sandi';
  static const String signIn = 'Masuk';
  static const String rememberMe = 'Ingat saya';
  static const String usernameRequired = 'Masukkan nama pengguna';
  static const String passwordRequired = 'Masukkan kata sandi';
  static const String showPassword = 'Tampilkan kata sandi';
  static const String hidePassword = 'Sembunyikan kata sandi';
  static const String invalidCredentials =
      'Username atau Password yang Anda masukkan salah. '
      'Periksa kembali dan coba lagi.';

  // Exit / sign out
  static const String exitTitle = 'Keluar dari ESI ERP?';
  static const String exitMessage = 'Apakah Anda ingin menutup aplikasi?';
  static const String stay = 'Tetap di sini';
  static const String signOutTitle = 'Keluar?';
  static const String signOutMessage =
      'Sesi dan kredensial yang tersimpan di perangkat ini akan dihapus.';
  static const String signOut = 'Keluar';
  static const String signOutDeleteLocalData =
      'Hapus data lokal di perangkat ini';
  static const String signOutDeleteLocalDataHint =
      'Data yang tersimpan untuk akun ini di perangkat akan dihapus permanen.';

  // Account / profile
  static const String myProfile = 'Profil Saya';
  static const String displayName = 'Nama tampilan';
  static const String organization = 'Organisasi';
  static const String userId = 'ID Pengguna';

  static String signedInAs(String username) => 'Masuk sebagai @$username';

  // Profile
  static const String profileTitle = 'Profil saya';
  static const String profileSubtitle = 'Kelola informasi dan pengaturan akun';
  static const String appVersion = '1.0.0';
  static const String employeeIdLabel = 'ID Karyawan';
  static const String activeStatus = 'Akun aktif';
  static const String myAccountSection = 'Akun saya';
  static const String settingsSection = 'Pengaturan';
  static const String helpInfoSection = 'Bantuan & informasi';

  static const String personalInfo = 'Informasi pribadi';
  static const String personalInfoSubtitle = 'Kelola data diri dan kontak Anda';
  static const String personalData = 'Data pribadi';
  static const String personalDataSubtitle = 'Kelola data diri Anda';
  static const String contactAddress = 'Kontak & alamat pribadi';
  static const String contactAddressSubtitle =
      'Kelola kontak & alamat pribadi Anda';
  static const String emergencyContact = 'Kontak darurat';
  static const String emergencyContactSubtitle = 'Kelola kontak darurat Anda';

  static const String employmentData = 'Data kepegawaian';
  static const String employmentDataSubtitle =
      'Informasi pekerjaan dan karyawan';
  static const String employmentDataPageSubtitle =
      'Informasi pekerjaan dan status karyawan';
  static const String employeePositionLabel = 'Jabatan';
  static const String employeeDepartmentLabel = 'Departemen';
  static const String workLocationLabel = 'Lokasi kerja';
  static const String employmentStatusLabel = 'Status kepegawaian';
  static const String joinDateLabel = 'Tanggal bergabung';
  static const String supervisorLabel = 'Atasan langsung';
  static const String employmentHrdTitle = 'Perlu memperbarui data pekerjaan?';
  static const String employmentHrdBody =
      'Data kepegawaian dikelola oleh HRD. Hubungi HRD jika ada informasi '
      'yang belum lengkap atau perlu dikoreksi.';
  static const String contactHrd = 'Hubungi HRD';
  static const String contactHrdComingSoon =
      'Fitur hubungi HRD belum tersedia.';
  static const String accountSecurity = 'Keamanan akun';
  static const String accountSecuritySubtitle = 'Ubah kata sandi akun';
  static const String accountSecurityPageSubtitle =
      'Ubah password dan jaga akses ke akun Anda';
  static const String notificationSettingsSubtitle =
      'Atur pemberitahuan aplikasi';
  static const String helpCenter = 'Pusat bantuan';
  static const String helpCenterSubtitle = 'Temukan jawaban';
  static const String aboutApp = 'Tentang aplikasi';
  static const String aboutAppSubtitle =
      'Informasi aplikasi dan kebijakan privasi';
  static const String aboutAppDescription =
      'ESI ERP adalah portal HR untuk mengelola data karyawan, '
      'presensi dan informasi perusahaan.';
  static const String signOutAccount = 'Keluar akun';

  static const String profileSaveNote =
      'Pastikan data kontak Anda selalu terbaru untuk menerima '
      'informasi dari HRD.';
  static const String saveChanges = 'Simpan perubahan';
  static const String saveSuccess = 'Perubahan berhasil disimpan.';
  static const String notFilled = 'Belum diisi';
  static const String selectDate = 'Pilih tanggal';

  static const String fullNameLabel = 'Nama lengkap';
  static const String accountEmailLabel = 'Email';
  static const String userIdLabel = 'ID Pengguna';
  static const String nikLabel = 'Nomor identitas (NIK)';
  static const String npwpLabel = 'Nomor NPWP';
  static const String birthPlaceLabel = 'Tempat lahir';
  static const String birthDateLabel = 'Tanggal lahir';
  static const String genderLabel = 'Jenis kelamin';
  static const String religionLabel = 'Agama';
  static const String bloodTypeLabel = 'Golongan Darah';
  static const String companyEmailLabel = 'Email Perusahaan';
  static const String personalEmailLabel = 'Email Pribadi';
  static const String phoneLabel = 'Nomor telepon';
  static const String ktpAddressLabel = 'Alamat KTP';
  static const String domicileAddressLabel = 'Alamat domisili';
  static const String emergencyNameLabel = 'Nama';
  static const String emergencyRelationLabel = 'Hubungan';

  static const String nameLettersOnly =
      'Nama hanya boleh berisi huruf dan spasi.';
  static const String npwpDigitsOnly = 'Nomor NPWP hanya boleh berisi angka.';
  static const String phoneDigitsOnly =
      'Nomor telepon hanya boleh berisi angka.';

  static const String saveErrorTitle = 'Gagal';
  static const String saveErrorPersonal =
      'Data pribadi yang Anda masukkan belum lengkap. '
      'Periksa kembali dan coba lagi.';
  static const String saveErrorContact =
      'Data kontak yang Anda masukkan belum lengkap. '
      'Periksa kembali dan coba lagi.';
  static const String saveErrorEmergency =
      'Data kontak darurat yang Anda masukkan belum lengkap. '
      'Periksa kembali dan coba lagi.';

  // Rekening bank
  static const String bankAccount = 'Rekening bank';
  static const String bankAccountSubtitle = 'Kelola rekening penerimaan gaji';
  static const String bankNameLabel = 'Nama bank';
  static const String bankNameHint = 'Pilih bank';
  static const String accountNumberLabel = 'Nomor rekening';
  static const String accountNumberHint = 'Masukkan nomor rekening';
  static const String accountHolderLabel = 'Nama pemilik rekening';
  static const String accountHolderNote =
      'Nama pemilik rekening harus sesuai dengan identitas karyawan.';
  static const String bankPrivacyTitle = 'Data rekening Anda bersifat pribadi';
  static const String bankPrivacyBody =
      'Periksa kembali nomor rekening sebelum menyimpan. '
      'Perubahan rekening akan ditinjau oleh HRD.';
  static const String saveBank = 'Simpan rekening';
  static const String saveBankSuccess = 'Rekening bank berhasil disimpan.';
  static const String showAccountNumber = 'Tampilkan nomor rekening';
  static const String hideAccountNumber = 'Sembunyikan nomor rekening';
  static const String saveErrorBank =
      'Data rekening bank yang Anda masukkan belum lengkap. '
      'Periksa kembali dan coba lagi.';

  // Keamanan akun
  static const String currentPasswordLabel = 'Password saat ini';
  static const String currentPasswordHint = 'Masukkan password saat ini';
  static const String newPasswordLabel = 'Password baru';
  static const String newPasswordHint = 'Masukkan password baru';
  static const String confirmNewPasswordLabel = 'Konfirmasi password baru';
  static const String confirmNewPasswordHint =
      'Masukkan konfirmasi password baru';
  static const String passwordRequirementsTitle = 'Ketentuan password';
  static const List<String> passwordRequirements = [
    'Minimal 8 karakter',
    'Kombinasi huruf besar dan huruf kecil',
    'Sertakan angka atau simbol',
  ];
  static const String updatePassword = 'Perbarui password';
  static const String passwordMismatch =
      'Tidak sesuai password baru yang Anda masukkan.';
  static const String currentPasswordWrong = 'Password saat ini tidak sesuai.';
  static const String newPasswordInvalid =
      'Password baru belum memenuhi ketentuan.';
  static const String saveErrorPassword =
      'Perbarui password Anda gagal. Periksa kembali dan coba lagi.';
  static const String savePasswordSuccess = 'Password berhasil diperbarui.';

  static const List<String> genderOptions = ['Laki-laki', 'Perempuan'];
  static const List<String> religionOptions = [
    'Islam',
    'Kristen',
    'Katolik',
    'Hindu',
    'Buddha',
    'Konghucu',
    'Kepercayaan',
    'Lainnya',
  ];
  static const List<String> bloodTypeOptions = [
    'A',
    'B',
    'AB',
    'O',
    'Tidak tahu',
  ];
  static const List<String> relationshipOptions = [
    'Ibu kandung',
    'Ayah kandung',
    'Suami',
    'Istri',
    'Saudara',
    'Lainnya',
  ];

  /// Bundled payroll banks used by Indonesian companies.
  ///
  /// Replace this with a server response and a local cache when the option
  /// endpoint is available.
  static const List<String> bankOptions = [
    'BCA',
    'Mandiri',
    'BNI',
    'BRI',
    'BTN',
    'BSI',
    'CIMB Niaga',
    'Permata',
    'Danamon',
    'Maybank',
    'Panin',
    'OCBC',
    'UOB',
    'Bank Mega',
    'BTPN',
    'BJB',
    'Bank DKI',
    'Bank Jatim',
    'Bank Jateng',
    'Bank Muamalat',
    'Bank Sinarmas',
    'Jago',
    'SeaBank',
    'Blu',
  ];

  // Dashboard
  static const String home = 'Beranda';
  static const String applications = 'Aplikasi';
  static const String more = 'Lainnya';
  static const String leaveRequest = 'Pengajuan Cuti';
  static const String salarySlip = 'Slip Gaji';
  static const String overtime = 'Lembur';
  static const String activity = 'Aktivitas';
  static const String approvalMenu = 'Persetujuan';
  static const String manualAttendance = 'Presensi Manual';
  static const String announcements = 'Pengumuman';
  static const String calendar = 'Kalender';
  static const String profile = 'Profil';
  static const String seeDetail = 'Lihat detail';
  static const String monthlySummary = 'Ringkasan bulan ini';
  static const String leaveRemaining = 'Saldo cuti';
  static const String pendingApproval = 'Pending approval';
  static const String medicalRemaining = 'Sisa medical';
  static const String workDays = 'Hari kerja';
  static const String attendanceComplete = 'Lengkap';
  static const String clockInShort = 'Jam masuk';
  static const String clockOutShort = 'Jam pulang';
  static const String showMedicalBalance = 'Tampilkan sisa medical';
  static const String hideMedicalBalance = 'Sembunyikan sisa medical';
  static const String noNotifications = 'Belum ada notifikasi baru.';
  static const String unknownValue = '—';
  static const String dashboardNoAnnouncements = 'Belum ada pengumuman.';
  static const String featureComingSoon = 'Fitur ini belum tersedia.';

  // Lainnya
  static const String morePageTitle = 'Lainnya';
  static const String moreFavorites = 'Favoritmu';
  static const String moreHumanResources = 'Human Resources';
  static const String moreSales = 'Sales';
  static const String moreProcurement = 'Procurement';
  static const String moreFinance = 'Finance';
  static const String moreInventory = 'Inventory';
  static const String morePresensi = 'Presensi';
  static const String moreCustomer = 'Pelanggan';
  static const String moreLeads = 'Leads';
  static const String moreQuotation = 'Penawaran';
  static const String moreSalesOrder = 'Sales order';
  static const String morePurchaseRequest = 'Purchase request';
  static const String morePurchaseOrder = 'Purchase order';
  static const String moreSupplier = 'Supplier';
  static const String moreGoodsReceipt = 'Penerimaan barang';
  static const String moreInvoice = 'Invoice';
  static const String moreReimbursementPayment = 'Pembayaran Reimbursement';
  static const String moreMedicalPayment = 'Pembayaran Medikal';
  static const String moreFinancialReport = 'Laporan keuangan';
  static const String moreStock = 'Stok barang';
  static const String moreStockTransfer = 'Transfer stok';
  static const String moreStockOpname = 'Stok opname';
  static const String moreWarehouse = 'Gudang';
  static const String moreMedicalClaim = 'Medikal Claim';
  static const String moreReimbursementClaim = 'Reimbursement Claim';

  // Pengajuan cuti
  static const String leavePageTitle = 'Pengajuan cuti';
  static const String leavePageSubtitle =
      'Pengajuan cuti atau izin Anda saat ini';
  static const String leaveBalanceTitle = 'Saldo cuti tersedia';
  static const String leaveBalanceUnit = 'Hari';
  static const String leaveStatusFilter = 'Status';
  static const String leaveMonthFilter = 'Bulan tahun';
  static const String monthPickerTitle = 'Pilih bulan dan tahun';
  static const String previousYear = 'Tahun sebelumnya';
  static const String nextYear = 'Tahun berikutnya';
  static const String leaveStatusAll = 'Semua';
  static const String leaveRequestsTitle = 'Semua pengajuan';
  static const String leaveSubmittedPrefix = 'Diajukan ';

  /// Number of days on a leave card, e.g. `2 hari`.
  static String leaveDayCount(int days) => '$days hari';
  static const String leaveStatusApproved = 'Disetujui';
  static const String leaveStatusRejected = 'Ditolak';
  static const String leaveStatusPending = 'Menunggu';
  static const String leaveStatusCancelled = 'Dibatalkan';
  static const String leaveEmpty = 'Tidak ada pengajuan pada filter ini.';
  static const String leaveAddRequest = 'Ajukan cuti';

  // Ajukan cuti
  static const String leaveCreateTitle = 'Ajukan cuti baru';
  static const String leaveCreateSubtitle =
      'Isi formulir pengajuan di bawah ini';
  static const String leaveFormTitle = 'Formulir pengajuan';
  static const String leaveTypeFieldLabel = 'Pilih cuti';
  static const String leaveTypeLabel = 'Pilih jenis cuti';
  static const String leaveStartDateLabel = 'Tanggal mulai';
  static const String leaveEndDateLabel = 'Tanggal selesai';
  static const String leaveDatePlaceholder = 'DD/MM/YYYY';
  static const String leaveDelegationLabel = 'Delegasi (opsional)';
  static const String leaveDelegationRowLabel = 'Delegasi';
  static const String leaveDelegationHint = 'Pilih delegasi untuk hand over';
  static const String leaveDelegationEmpty = 'Tidak ada';
  static const String leaveTypeRowLabel = 'Jenis cuti';
  static const String leaveReasonLabel = 'Alasan cuti';
  static const String leaveReasonHint = 'Tulis alasan cuti Anda secara lengkap';
  static const String leaveAttachmentLabel = 'Lampiran pendukung';
  static const String leaveOptional = '(opsional)';
  static const String leaveAttachmentPick = 'Klik untuk upload file Anda';
  static const String leaveAttachmentTypes =
      'Format: PDF, PNG, JPG, WEBP, DOC (Maks 10MB)';
  static const String leaveAttachmentRemove = 'Hapus lampiran';
  static const String leaveSubmit = 'Ajukan sekarang';
  static const String leaveRequiredField = 'Wajib diisi';
  static const String leaveAttachmentTooLarge = 'Ukuran lampiran maksimal 5MB.';
  static const String leaveAttachmentPickFailed =
      'Lampiran tidak dapat dibaca.';
  static const String leaveDelegatesFailed =
      'Daftar delegasi gagal dimuat. Coba lagi.';
  static const String leaveAttachmentSomeSkipped =
      'Sebagian lampiran dilewati: format harus PDF, PNG, atau JPG dan maksimal 5MB.';

  // Detail pengajuan cuti
  static const String leaveDetailTitle = 'Detail pengajuan cuti';
  static const String leaveDetailSubtitle =
      'Detail pengajuan cuti atau Izin Anda saat ini';
  static const String leaveInfoSection = 'Informasi pengajuan';
  static const String leaveApprovalSection = 'Persetujuan pengajuan';
  static const String leaveAttachmentSection = 'Lampiran pendukung';
  static const String leaveTotalDaysLabel = 'Total Hari';
  static const String leaveDownload = 'Download';
  static const String leaveDownloadSuccess = 'File berhasil disimpan.';
  static const String leaveDownloadFailed = 'File gagal disimpan.';
  static const String leaveAttachmentUnavailable =
      'File lampiran tidak tersedia.';

  // Notifikasi unduhan lampiran
  static const String downloadNotificationTitle = 'Unduhan file';
  static String downloadNotificationStarted(String name) => 'Mengunduh $name…';
  static String downloadNotificationProgress(String name, int percent) =>
      '$name • $percent%';
  static const String downloadNotificationCompleteTitle = 'Unduhan selesai';
  static String downloadNotificationComplete(String name) =>
      '$name tersimpan di folder Download.';
  static const String downloadNotificationFailedTitle = 'Unduhan gagal';
  static String downloadNotificationFailed(String name) =>
      '$name tidak dapat diunduh.';

  // Halaman unduhan
  static const String downloadsTitle = 'Unduhan';
  static const String downloadsSubtitle =
      'File yang sudah Anda simpan dari aplikasi';
  static const String downloadsEmpty = 'Belum ada file yang diunduh.';
  static const String downloadsEmptyHint =
      'File yang Anda unduh dari lampiran pengajuan akan muncul di sini.';
  static const String downloadsOpenFailed =
      'File tidak dapat dibuka. Periksa folder Download pada perangkat.';
  static const String downloadsSavedAt = 'Diunduh';
  static const String leaveNotFound = 'Pengajuan cuti tidak ditemukan.';
  static const String leaveApprovalPending = 'Menunggu persetujuan';
  static const String leaveNoAttachment = 'Tidak ada lampiran.';
  static const String leaveDaysUnit = 'hari';
  static const String leaveApproverFallback = 'Atasan langsung';
  static const String leaveFallbackTitle = 'Cuti';
  static const String leaveRequesterFallback = 'Karyawan';
  static const String leaveLoadFailed = 'Pengajuan cuti gagal dimuat.';

  // Persetujuan cuti (approver)
  static const String approvalsTitle = 'Persetujuan cuti';
  static const String approvalsSubtitle =
      'Kelola dan verifikasi cuti seluruh tim Anda';
  static const String approvalsEmpty =
      'Tidak ada pengajuan yang menunggu persetujuan.';
  static const String approvalsHistoryTitle = 'Riwayat persetujuan';
  static const String approvalsHistorySubtitle =
      'Dokumen yang pernah Anda proses';
  static const String approvalsHistoryEmpty =
      'Belum ada dokumen yang Anda proses.';
  static const String approvalsPendingTab = 'Menunggu';
  static const String approvalsHistoryTab = 'Riwayat';
  static const String approvalsTeamTitle = 'Pengajuan tim';
  static const String approvalsLatest = 'Terbaru';
  static const String approvalDetailTitle = 'Detail persetujuan cuti';
  static const String approvalDetailSubtitle =
      'Tinjau pengajuan sebelum mengambil keputusan';
  static const String approvalInfoSection = 'Rincian pengajuan';
  static const String approvalAttachmentOptional = '(opsional)';
  static const String approvalNoteAtasan = 'Catatan atasan';
  static const String approvalNoteHr = 'Catatan HR';
  static const String approvalNoteHint = 'Tambahkan catatan keputusan...';
  static const String approvalNoteRequired =
      'Wajib diisi jika pengajuan ditolak.';
  static const String approvalNoteMissing =
      'Catatan wajib diisi sebelum menolak pengajuan.';
  static const String approvalApprove = 'Setujui';
  static const String approvalReject = 'Tolak';
  static const String approvalStepLabel = 'Level';
  static const String approvalRequesterLabel = 'Pemohon';
  static const String approvalDocumentLabel = 'No. pengajuan';
  static const String approvalHistorySection = 'Riwayat persetujuan';
  static const String approvalLoadFailed = 'Antrean persetujuan gagal dimuat.';
  static const String approvalHistoryLoadFailed =
      'Riwayat persetujuan gagal dimuat.';
  static const String approvalApproveConfirmTitle = 'Setujui pengajuan?';
  static const String approvalApproveConfirmBody =
      'Apakah Anda menyetujui pengajuan ini?';
  static const String approvalApproveConfirmAction = 'Ya, setujui';
  static const String approvalRejectConfirmTitle = 'Tolak pengajuan?';
  static const String approvalRejectConfirmBody =
      'Pengajuan akan ditolak dan tidak dapat diubah lagi.';
  static const String approvalRejectConfirmAction = 'Ya, tolak';
  static const String approvalCancel = 'Batal';

  // Persetujuan hub
  static const String approvalHubTitle = 'Persetujuan';
  static const String approvalHubSubtitle =
      'Kelola dan verifikasi pengajuan tim Anda';
  static const String approvalLeaveMenu = 'Persetujuan cuti';
  static const String approvalLeaveMenuSubtitle =
      'Kelola dan verifikasi cuti seluruh tim Anda';
  static const String approvalOvertimeMenu = 'Persetujuan lembur';
  static const String approvalOvertimeMenuSubtitle =
      'Kelola dan verifikasi lembur seluruh tim Anda';
  static const String approvalAttendanceMenu = 'Persetujuan absen';
  static const String approvalAttendanceMenuSubtitle =
      'Kelola dan verifikasi absensi manual seluruh tim Anda';
  static const String approvalMedicalClaimMenu = 'Persetujuan Medical Claim';
  static const String approvalMedicalClaimMenuSubtitle =
      'Kelola dan verifikasi klaim medis karyawan';
  static const String approvalReimbursementMenu =
      'Persetujuan Reimbursement Claim';
  static const String approvalReimbursementMenuSubtitle =
      'Kelola dan verifikasi klaim reimbursement karyawan';

  // Persetujuan lembur / absen
  static const String approvalOvertimeTitle = 'Persetujuan lembur';
  static const String approvalOvertimeSubtitle =
      'Kelola dan verifikasi lembur seluruh tim Anda';
  static const String approvalOvertimeEmpty =
      'Tidak ada pengajuan lembur yang menunggu persetujuan.';
  static const String approvalOvertimeHistoryEmpty =
      'Belum ada pengajuan lembur yang Anda proses.';
  static const String approvalOvertimeDetailTitle = 'Detail persetujuan lembur';
  static const String approvalOvertimeDetailSubtitle =
      'Tinjau pengajuan sebelum mengambil keputusan';
  static const String approvalOvertimeHistoryLabel = 'Persetujuan lembur';
  static const String approvalAttendanceTitle = 'Persetujuan presensi manual';
  static const String approvalAttendanceSubtitle =
      'Kelola dan verifikasi presensi manual seluruh tim Anda';
  static const String approvalAttendancePendingSection = 'Menunggu verifikasi';
  static const String approvalAttendanceHistorySection = 'Riwayat pengajuan';
  static const String approvalAttendanceEmpty =
      'Tidak ada presensi manual yang menunggu persetujuan.';
  static const String approvalAttendanceHistoryEmpty =
      'Belum ada presensi manual yang Anda proses.';
  static const String approvalAttendanceDetailTitle =
      'Verifikasi presensi manual';
  static const String approvalAttendanceDetailSubtitle =
      'Tinjau pengajuan sebelum mengambil keputusan';
  static const String approvalAttendanceHistoryLabel = 'Presensi manual';
  static const String approvalMedicalClaimTitle = 'Persetujuan Medical Claim';
  static const String approvalMedicalClaimSubtitle =
      'Kelola dan verifikasi klaim medis karyawan';
  static const String approvalMedicalClaimEmpty =
      'Tidak ada klaim medis yang menunggu persetujuan.';
  static const String approvalMedicalClaimHistoryEmpty =
      'Belum ada klaim medis yang Anda proses.';
  static const String approvalMedicalClaimDetailTitle =
      'Detail persetujuan klaim';
  static const String approvalMedicalClaimDetailSubtitle =
      'Tinjau pengajuan sebelum mengambil keputusan';
  static const String approvalMedicalClaimHistoryLabel = 'Medical Claim';
  static const String approvalReimbursementTitle =
      'Persetujuan Reimbursement Claim';
  static const String approvalReimbursementSubtitle =
      'Kelola dan verifikasi klaim reimbursement karyawan';
  static const String approvalReimbursementEmpty =
      'Tidak ada klaim reimbursement yang menunggu persetujuan.';
  static const String approvalReimbursementHistoryEmpty =
      'Belum ada klaim reimbursement yang Anda proses.';
  static const String approvalReimbursementDetailTitle =
      'Detail persetujuan reimbursement';
  static const String approvalReimbursementDetailSubtitle =
      'Tinjau pengajuan sebelum mengambil keputusan';
  static const String approvalReimbursementHistoryLabel = 'Reimbursement';
  static const String approvalSubmittedPrefix = 'Diajukan ';
  static const String attendanceDateLabel = 'Tanggal';
  static const String attendanceClockInLabel = 'Jam masuk';
  static const String attendanceClockOutLabel = 'Jam pulang';
  static const String attendanceLocationInLabel = 'Lokasi masuk';
  static const String attendanceLocationOutLabel = 'Lokasi keluar';
  static const String attendanceNoteInLabel = 'Alasan masuk';
  static const String attendanceNoteOutLabel = 'Alasan pulang';
  static const String attendanceReasonLabel = 'Alasan absensi';
  static const String attendanceInfoSection = 'Informasi pengajuan';
  static const String attendanceFallbackTitle = 'Presensi manual';

  // Presensi manual (karyawan)
  static const String attendancePageTitle = 'Presensi manual';
  static const String attendancePageSubtitle = 'Ajukan presensi manual Anda';
  static const String attendanceHistoryTitle = 'Riwayat presensi manual';
  static const String attendanceStatusFilter = 'Status';
  static const String attendanceMonthFilter = 'Bulan tahun';
  static const String attendanceNewRequest = 'Buat pengajuan baru';
  static const String attendanceSubmit = 'Ajukan presensi';
  static const String attendanceDetailTitle = 'Rincian presensi';
  static const String attendanceFormDateLabel = 'Tanggal';
  static const String attendanceFormInTimeLabel = 'Jam masuk';
  static const String attendanceFormOutTimeLabel = 'Jam pulang';
  static const String attendanceFormInReasonLabel = 'Alasan masuk';
  static const String attendanceFormOutReasonLabel = 'Alasan pulang';
  static const String attendanceInReasonHint = 'Tulis alasan masuk Anda';
  static const String attendanceOutReasonHint = 'Tulis alasan pulang Anda';
  static const String attendanceTimePlaceholder = '00:00';
  static const String attendanceWib = 'WIB';
  static const String attendanceInPrefix = 'Jam masuk';
  static const String attendanceOutPrefix = 'Jam pulang';
  static const String attendanceStatusPending = 'Menunggu';
  static const String attendanceStatusApproved = 'Disetujui';
  static const String attendanceStatusRejected = 'Ditolak';
  static const String attendanceWaitingFooter = 'Menunggu persetujuan atasan';
  static const String attendanceRejectedFooter =
      'Pengajuan ditolak. Silakan ajukan kembali.';
  static const String attendanceEmpty =
      'Belum ada pengajuan presensi manual bulan ini.';
  static const String attendanceLoadFailed = 'Pengajuan presensi gagal dimuat.';
  static const String attendanceNotFound =
      'Pengajuan presensi tidak ditemukan.';
  static const String attendanceSubmitSuccess =
      'Pengajuan presensi manual berhasil dikirim.';
  static const String attendanceTimeOrderInvalid =
      'Jam pulang harus setelah jam masuk.';
  static const String attendanceClockRequired =
      'Anda harus mengisi jam masuk atau jam pulang, atau keduanya.';
  static const String attendanceAttachmentSection = 'Lampiran pendukung';
  static const String attendanceAttachmentTypes =
      'Format: PNG, JPG, JPEG (Maks 5MB)';
  static const String attendanceAttachmentTooLarge =
      'Ukuran lampiran maksimal 5MB.';
  static const String attendanceAttachmentSkipped =
      'Sebagian lampiran dilewati: format harus PNG, JPG, atau JPEG dan '
      'maksimal 5MB.';
  static const String attendanceAttachmentPickFailed =
      'Lampiran tidak dapat dibaca.';

  // Dashboard clock-in/out selfie page
  static const String clockFaceTitle = 'Presensi wajah';
  static const String clockTabIn = 'Clock in';
  static const String clockTabOut = 'Clock out';
  static const String clockFaceGuideTitle = 'Posisikan wajah di dalam bingkai';
  static const String clockFaceGuideBody =
      'Tatap kamera dan pastikan wajah terlihat jelas dengan pencahayaan '
      'yang cukup.';
  static const String clockFrontCamera = 'Kamera depan';
  static const String clockPresensi = 'Presensi';
  static const String clockFooterIn =
      'Verifikasi wajah untuk mencatat waktu masuk Anda.';
  static const String clockFooterOut =
      'Verifikasi wajah untuk mengakhiri presensi hari ini.';
  static const String clockPageSubtitle =
      'Pastikan wajah Anda terlihat jelas di dalam bingkai';
  static const String clockPermissionTitle = 'Izin Presensi';
  static const String clockPermissionBody =
      'Presensi memerlukan akses kamera dan lokasi presisi untuk melanjutkan.';
  static const String clockNoteHint = 'Catatan (opsional)';
  static const String clockSubmit = 'Kirim';
  static const String clockCancel = 'Batal';
  static const String clockTipsTitle = 'Tips:';
  static const String clockTipsBody =
      'Pastikan Anda berada di ruangan dengan pencahayaan cukup, wajah '
      'terlihat jelas, dan kamera dalam kondisi stabil.';
  static const String clockAllow = 'Izinkan';
  static const String clockRetry = 'Coba lagi';
  static const String clockOpenSettings = 'Buka Pengaturan';
  static const String clockCameraPermissionTitle = 'Izin kamera diperlukan';
  static const String clockCameraPermissionBody =
      'Aktifkan izin kamera untuk mengambil foto selfie presensi.';
  static const String clockCameraBlockedBody =
      'Izin kamera diblokir. Aktifkan kamera di pengaturan aplikasi.';
  static const String clockCameraUnavailable =
      'Kamera tidak tersedia di perangkat ini.';
  static const String clockCameraStarting = 'Menyiapkan kamera…';
  static const String clockPreparing = 'Menyiapkan presensi…';
  static const String clockPermissionRequired =
      'Izin kamera dan lokasi diperlukan untuk presensi.';
  static const String clockAlreadyIn =
      'Anda sudah melakukan presensi masuk hari ini.';
  static const String clockAlreadyOut =
      'Anda sudah melakukan presensi keluar hari ini.';
  static const String clockLocationLoading = 'Mengambil lokasi…';
  static const String clockLocationRequired =
      'Lokasi presisi diperlukan untuk presensi.';
  static const String clockLocationEnableTitle = 'Aktifkan layanan lokasi';
  static const String clockLocationEnableBody =
      'Aktifkan lokasi perangkat agar presensi dapat mencatat posisi Anda.';
  static const String clockLocationEnableAction = 'Aktifkan Lokasi';
  static const String clockLocationPermissionRequired =
      'Izin lokasi diperlukan untuk presensi.';
  static const String clockSubmitting = 'Mengirim presensi…';
  static const String clockSuccessFallback = 'Presensi berhasil dikirim.';
  static const String clockTodayOnly =
      'Presensi hanya tersedia untuk hari ini.';
  static const String clockPhotoFailed = 'Foto presensi gagal diambil.';

  static String attendanceClockLabel(String clock) => '$clock WIB';

  static String attendanceApprovedFooter(DateTime date) =>
      'Disetujui pada ${formatDateShort(date)} • '
      '${formatClock(date)} WIB';

  // Medical claim (local fixtures until the backend endpoint exists)
  static const String medicalClaimTitle = 'Medical Claim';
  static const String medicalClaimSubtitle = 'Ringkasan klaim medis Anda';
  static const String medicalClaimBalanceTitle = 'Sisa saldo';
  static const String medicalClaimBalanceHidden = 'Rp •••••••';
  static const String medicalClaimShowBalance = 'Tampilkan sisa saldo';
  static const String medicalClaimHideBalance = 'Sembunyikan sisa saldo';
  static const String medicalClaimHistoryTitle = 'Riwayat klaim';
  static const String medicalClaimStatusFilter = 'Status';
  static const String medicalClaimMonthFilter = 'Bulan tahun';
  static const String medicalClaimStatusAll = 'Semua';
  static const String medicalClaimPendingTab = 'Menunggu';
  static const String medicalClaimHistoryTab = 'Riwayat';
  static const String medicalClaimEmpty = 'Belum ada klaim medis.';
  static const String medicalClaimNotFound = 'Klaim medis tidak ditemukan.';
  static const String medicalClaimAdd = 'Ajukan klaim';
  static const String medicalClaimNominalLabel = 'Nominal pengajuan';
  static const String medicalClaimCreateTitle = 'Ajukan klaim';
  static const String medicalClaimCreateSubtitle =
      'Lengkapi data klaim medis Anda';
  static const String medicalClaimFormTitle = 'Pengajuan klaim baru';
  static const String medicalClaimTypeLabel = 'Jenis perawatan';
  static const String medicalClaimTypeOutpatient = 'Rawat jalan';
  static const String medicalClaimTypeInpatient = 'Rawat inap';
  static const String medicalClaimFacilityLabel = 'Fasilitas kesehatan';
  static const String medicalClaimFacilityHint = 'Nama fasilitas kesehatan';
  static const String medicalClaimAmountLabel = 'Nominal pengajuan';
  static const String medicalClaimAmountHint = '0';
  static const String medicalClaimDescriptionLabel = 'Deskripsi';
  static const String medicalClaimDescriptionHint =
      'Tulis deskripsi klaim Anda';
  static const String medicalClaimAttachmentLabel = 'Lampiran pendukung';
  static const String medicalClaimAttachmentOptional = '(opsional)';
  static const String medicalClaimAttachmentPick =
      'Klik untuk upload file Anda';
  static const String medicalClaimAttachmentTypes =
      'Format: PDF, PNG, JPG, PNG (Maks 5MB)';
  static const String medicalClaimAttachmentTooLarge =
      'Ukuran lampiran maksimal 5MB.';
  static const String medicalClaimAttachmentPickFailed =
      'Lampiran tidak dapat dibaca.';
  static const String medicalClaimAttachmentUnavailable =
      'Lampiran tidak tersedia.';
  static const String medicalClaimSubmit = 'Kirim pengajuan';
  static const String medicalClaimRequiredField = 'Wajib diisi';
  static const String medicalClaimSubmitSuccess =
      'Pengajuan klaim berhasil dikirim.';
  static const String medicalClaimSaveFailed =
      'Pengajuan klaim gagal disimpan. Coba lagi.';
  static const String medicalClaimDecisionFailed =
      'Keputusan klaim gagal disimpan. Coba lagi.';
  static const String medicalClaimLoadFailed =
      'Klaim medis tidak dapat dimuat.';
  static const String medicalClaimDetailTitle = 'Detail klaim';
  static const String medicalClaimDetailSubtitle =
      'Rincian pengajuan klaim medis';
  static const String medicalClaimEmployeeDetailTitle = 'Detail medical klaim';
  static const String medicalClaimApprovalDetailTitle =
      'Persetujuan medical klaim';
  static const String medicalClaimApprovalSubtitle =
      'Tinjau pengajuan klaim medis karyawan';
  static const String medicalClaimDetailSection = 'Rincian pengajuan';
  static const String medicalClaimTypeRowLabel = 'Jenis perawatan';
  static const String medicalClaimFacilityRowLabel = 'Fasilitas kesehatan';
  static const String medicalClaimDescriptionRowLabel = 'Deskripsi';
  static const String medicalClaimAttachmentRowLabel = 'Lampiran pendukung';
  static const String medicalClaimStatusSection = 'Status persetujuan';
  static const String medicalClaimStepSubmitted = 'Pengajuan dikirim';
  static const String medicalClaimStepVerification = 'Verifikasi dan Approval';
  static const String medicalClaimStepPayment = 'Pembayaran';
  static const String medicalClaimStepInReview = 'Sedang ditinjau';
  static const String medicalClaimStepApproved = 'Disetujui';
  static const String medicalClaimStepRejected = 'Ditolak';
  static const String medicalClaimStepWaiting =
      'Menunggu verifikasi dan approval';
  static const String medicalClaimStepCompleted = 'Selesai';
  static const String medicalClaimStepNotContinued = 'Tidak dilanjutkan';
  static const String medicalClaimHrNoteLabel = 'Catatan HR';
  static const String medicalClaimHrNoteHint = 'Tambahkan catatan keputusan...';
  static const String medicalClaimHrNoteHelper =
      'Wajib diisi jika pengajuan ditolak atau ditunda.';
  static const String medicalClaimHrNoteMissing = 'Catatan HR wajib diisi.';
  static const String medicalClaimReject = 'Tolak';
  static const String medicalClaimApprove = 'Setujui';
  static const String medicalClaimRejectSuccess = 'Pengajuan klaim ditolak.';
  static const String medicalClaimApproveSuccess = 'Pengajuan klaim disetujui.';
  static const String medicalClaimStatusPending = 'Menunggu';
  static const String medicalClaimStatusInReview = 'Ditinjau';
  static const String medicalClaimStatusApproved = 'Disetujui';
  static const String medicalClaimStatusRejected = 'Ditolak';

  // Reimbursement Claim (local-only)
  static const String reimbursementTitle = 'Reimbursement';
  static const String reimbursementSubtitle =
      'Ringkasan klaim reimbursement Anda';
  static const String reimbursementHistoryTitle = 'Riwayat klaim';
  static const String reimbursementEmpty = 'Belum ada klaim reimbursement.';
  static const String reimbursementNotFound =
      'Klaim reimbursement tidak ditemukan.';
  static const String reimbursementAdd = 'Ajukan reimbursement';
  static const String reimbursementCreateTitle = 'Ajukan reimbursement';
  static const String reimbursementCreateSubtitle =
      'Lengkapi pengajuan reimbursement Anda';
  static const String reimbursementFormTitle = 'Pengajuan reimbursement';
  static const String reimbursementTitleLabel = 'Judul';
  static const String reimbursementTitleHint = 'Tulis judul reimbursement';
  static const String reimbursementAmountLabel = 'Nominal pengajuan';
  static const String reimbursementAmountHint = '0';
  static const String reimbursementDescriptionLabel = 'Deskripsi';
  static const String reimbursementDescriptionHint =
      'Tulis deskripsi pengajuan Anda';
  static const String reimbursementAttachmentLabel = 'Lampiran pendukung';
  static const String reimbursementSubmit = 'Kirim pengajuan';
  static const String reimbursementSubmitSuccess =
      'Pengajuan reimbursement berhasil dikirim.';
  static const String reimbursementSaveFailed =
      'Pengajuan reimbursement gagal disimpan.';
  static const String reimbursementLoadFailed =
      'Klaim reimbursement gagal dimuat.';
  static const String reimbursementDetailTitle = 'Detail reimbursement';
  static const String reimbursementDetailSubtitle =
      'Detail pengajuan reimbursement Anda';
  static const String reimbursementDetailSection = 'Rincian pengajuan';
  static const String reimbursementTitleRowLabel = 'Judul';
  static const String reimbursementDescriptionRowLabel = 'Deskripsi';
  static const String reimbursementAttachmentRowLabel = 'Lampiran pendukung';
  static const String reimbursementStatusSection = 'Status persetujuan';
  static const String reimbursementEmployeeDetailTitle = 'Detail reimbursement';
  static const String reimbursementApprovalDetailTitle = 'Detail reimbursement';

  // Pengumuman
  static const String announcementsPageTitle = 'Pengumuman';
  static const String announcementsPageSubtitle =
      'Informasi dan pengumuman terbaru untuk Anda';
  static const String announcementsListTitle = 'Semua pengumuman';
  static const String announcementEmpty = 'Belum ada pengumuman.';
  static const String announcementLoadFailed = 'Pengumuman gagal dimuat.';
  static const String announcementNotFound = 'Pengumuman tidak ditemukan.';
  static const String announcementDetailTitle = 'Detail pengumuman';
  static const String announcementDetailSubtitle =
      'Informasi pengumuman perusahaan';
  static const String announcementInfoSection = 'Informasi pengumuman';
  static const String announcementDescriptionSection = 'Deskripsi';
  static const String announcementStatusLabel = 'Status';
  static const String announcementCategoryLabel = 'Kategori';
  static const String announcementOrganizationLabel = 'Organisasi';
  static const String announcementStartDateLabel = 'Mulai';
  static const String announcementEndDateLabel = 'Selesai';
  static const String announcementCreatedByLabel = 'Dibuat oleh';
  static const String announcementCreatedAtLabel = 'Dibuat';
  static const String announcementActive = 'Aktif';
  static const String announcementInactive = 'Berakhir';
  static const String announcementFallbackTitle = 'Pengumuman';
  static const String announcementNoDescription = '-';

  // Aktivitas
  static const String activityPageTitle = 'Aktivitas';
  static const String activityPageSubtitle = 'Aktivitas Anda saat ini';
  static const String activityStatusFilter = 'Riwayat';
  static const String activityMonthFilter = 'Bulan tahun';
  static const String activityHistoryTitle = 'Riwayat Aktivitas';
  static const String activityEmpty = 'Tidak ada aktivitas pada filter ini.';
  static const String activityAdd = 'Tambah aktivitas';
  static const String activityLoadFailed = 'Aktivitas gagal dimuat.';
  static const String activityNotFound = 'Aktivitas tidak ditemukan.';
  static const String activityCreateTitle = 'Formulir aktivitas baru';
  static const String activityCreateSubtitle =
      'Isi formulir aktivitas baru Anda di bawah ini';
  static const String activityFormTitle = 'Formulir Aktivitas';
  static const String activityIdLabel = 'ID Aktivitas';
  static const String activityIdAuto = 'Otomatis';
  static const String activityTitleLabel = 'Judul aktivitas';
  static const String activityTitleHint = 'Tulis judul aktivitas Anda';
  static const String activityDescriptionLabel = 'Deskripsi aktivitas';
  static const String activityDescriptionHint =
      'Tulis deskripsi aktivitas Anda secara lengkap';
  static const String activityStartDateLabel = 'Tanggal mulai';
  static const String activityTargetDateLabel = 'Tanggal selesai';
  static const String activityPriorityLabel = 'Prioritas';
  static const String activityPriorityHint = 'Pilih prioritas';
  static const String activityAssigneesLabel = 'Penerima aktivitas';
  static const String activityAssigneesHint = 'Cari nama penerima aktivitas';
  static const String activityAssigneesEmpty = 'Tidak ada karyawan yang cocok.';
  static const String activityAssigneesLoadFailed =
      'Daftar karyawan gagal dimuat.';
  static const String activityRemoveAssignee = 'Hapus penerima';
  static const String activityRemoveAssigneeAction = 'Hapus';
  static const String activityRemoveAssigneeConfirmTitle = 'Hapus penerima?';
  static const String activityRemoveAssigneeSuccess =
      'Penerima berhasil dihapus.';
  static const String activityRemoveAssigneeFailed = 'Penerima gagal dihapus.';
  static const String activitySubmit = 'Buat Aktivitas';
  static const String activityRequiredField = 'Wajib diisi';
  static const String activityDateInvalid =
      'Tanggal selesai tidak boleh sebelum tanggal mulai.';
  static const String activityCreateSuccess = 'Aktivitas berhasil dibuat.';
  static const String activityCreateFailed = 'Aktivitas gagal dibuat.';
  static const String activityDetailTitle = 'Detail aktivitas';
  static const String activityDetailSubtitle = 'Detail aktivitas Anda saat ini';
  static const String activityInfoSection = 'Informasi pengajuan';
  static const String activityDescriptionSection = 'Deskripsi aktivitas';
  static const String activityAssigneesSection = 'Penerima aktivitas';
  static const String activityNoAssignees = 'Tidak ada penerima.';
  static const String activityNoDescription = '-';
  static const String activityCreatedAtPrefix = 'Dibuat pada';
  static const String activityCardTitle = 'Aktivitas';
  static const String activityIdRowLabel = 'ID aktivitas';
  static const String activityPicLabel = 'Pembuat';
  static const String activityStartDateRowLabel = 'Tanggal mulai';
  static const String activityTargetDateRowLabel = 'Tanggal selesai';
  static const String activityTitleRowLabel = 'Judul aktivitas';
  static const String activityStatusLabel = 'Status';
  static const String activityPriorityRowLabel = 'Prioritas';
  static const String activityProgressLabel = 'Progres';
  static const String activityStatusInProgress = 'Berjalan';
  static const String activityStatusCompleted = 'Selesai';
  static const String activityStatusCancelled = 'Dibatalkan';
  static const String activityPriorityHigh = 'Tinggi';
  static const String activityPriorityMedium = 'Sedang';
  static const String activityPriorityLow = 'Rendah';
  static const String activityStatusAll = 'Semua';
  static const String activityCompletedDateRowLabel = 'Selesai';
  static const String activityCompleteConfirmTitle = 'Selesaikan aktivitas?';
  static const String activityCompleteConfirmMessage =
      'Aktivitas ini akan ditandai selesai.';
  static const String activityCompleteAction = 'Selesaikan';
  static const String activityCompleteSuccess =
      'Aktivitas berhasil diselesaikan.';
  static const String activityCancelConfirmTitle = 'Batalkan aktivitas?';
  static const String activityCancelReasonHint =
      'Tulis alasan pembatalan (opsional)';
  static const String activityCancelAction = 'Batalkan';
  static const String activityCancelSuccess = 'Aktivitas berhasil dibatalkan.';
  static const String activityActionFailed = 'Aktivitas gagal diperbarui.';

  // Task list on the activity detail page.
  static const String activityTaskHistoryTitle = 'Riwayat Task';
  static const String activityAddTask = 'Tambah';
  static const String activityTaskEmpty = 'Belum ada task.';
  static const String activityTaskTableId = 'ID Task';
  static const String activityTaskTableStart = 'Tanggal mulai';
  static const String activityTaskTableEnd = 'Tanggal selesai';
  static const String activityTaskTableTitle = 'Judul task';
  static const String activityTaskTableStatus = 'Status';
  static const String activityTaskTableAction = 'Aksi';
  static const String activityTaskTasksSection = 'Daftar task';
  static const String activityTaskFilteredEmpty =
      'Tidak ada task dengan status ini.';
  static const String activityTaskFilterAll = 'All';
  static const String activityTaskFilterCancelled = 'Cancelled';
  static const String activityTaskFilterCompleted = 'Completed';
  static const String activityTaskCreatedLabel = 'Dibuat';
  static const String activityTaskTargetLabel = 'Target';
  static const String activityTaskCompletedLabel = 'Selesai';
  static const String activityTaskDetailButton = 'Lihat Detail';
  static const String activityTaskDetailTitle = 'Detail task';
  static const String activityTaskDetailSubtitle = 'Detail task Anda saat ini';
  static const String activityTaskCardTitle = 'Task';
  static const String activityTaskUntitled = 'Task tanpa judul';
  static const String activityTaskDescriptionLabel = 'Deskripsi task';
  static const String activityTaskAssigneeLabel = 'Penerima';
  static const String activityTaskAttachmentLabel = 'Lampiran pendukung';
  static const String activityTaskAttachmentSection = 'Lampiran pendukung';
  static const String activityTaskNoAttachment = 'Tidak ada lampiran.';
  static const String activityTaskCancellationReasonLabel = 'Alasan pembatalan';
  static const String activityTaskCompleteAction = 'Tandai selesai';
  static const String activityTaskCancelAction = 'Batalkan task';
  static const String activityTaskCompleteConfirmTitle = 'Selesaikan task?';
  static const String activityTaskCompleteConfirmMessage =
      'Task ini akan ditandai selesai.';
  static const String activityTaskCancelConfirmTitle = 'Batalkan task?';
  static const String activityTaskCancelReasonHint =
      'Tulis alasan pembatalan (opsional)';
  static const String activityTaskCompleteSuccess =
      'Task berhasil diselesaikan.';
  static const String activityTaskCancelSuccess = 'Task berhasil dibatalkan.';
  static const String activityTaskActionFailed = 'Task gagal diperbarui.';
  static const String activityTaskStatusPending = 'Pending';
  static const String activityTaskStatusInProgress = 'Proses';
  static const String activityTaskStatusCompleted = 'Selesai';
  static const String activityTaskStatusCancelled = 'Dibatalkan';
  static const String activityTaskCreateTitle = 'Tambah Task';
  static const String activityTaskCreateSubtitle =
      'Isi formulir task Anda di bawah ini';
  static const String activityTaskFormTitle = 'Formulir tambah task';
  static const String activityTaskIdLabel = 'ID task';
  static const String activityTaskIdAuto = 'Otomatis';
  static const String activityTaskStartLabel = 'Tanggal mulai';
  static const String activityTaskEndLabel = 'Tanggal selesai';
  static const String activityTaskTitleLabel = 'Judul task';
  static const String activityTaskTitleHint = 'Tulis judul task Anda';
  static const String activityTaskDescriptionHint =
      'Tulis deskripsi task Anda secara lengkap';
  static const String activityTaskAttachmentPick =
      'Klik untuk upload file Anda';
  static const String activityTaskAttachmentTypes =
      'Format: PDF, PNG, JPG (Maks 5MB)';
  static const String activityTaskSubmit = 'Ajukan sekarang';
  static const String activityTaskCreateSuccess = 'Task berhasil dibuat.';
  static const String activityTaskCreateFailed = 'Task gagal dibuat.';
  static const String activityTaskDateInvalid =
      'Tanggal selesai tidak boleh sebelum tanggal mulai.';
  static const String activityTaskNotFound = 'Task tidak ditemukan.';
  static const String activityAttachmentPickFailed = 'Lampiran gagal dipilih.';
  static const String activityAttachmentTooLarge = 'Ukuran file maksimal 5MB.';
  static const String activityDownloadSuccess = 'File berhasil disimpan.';
  static const String activityDownloadFailed = 'File gagal disimpan.';
  static const String activityAttachmentUnavailable =
      'Lampiran tidak tersedia.';

  static String activityCreatedAt(DateTime date) =>
      '$activityCreatedAtPrefix ${formatDate(date)}';

  static String activityRemoveAssigneeConfirmMessage(String name) =>
      'Hapus $name dari aktivitas ini?';

  // Lembur
  static const String overtimePageTitle = 'Lembur';
  static const String overtimePageSubtitle = 'Lembur Anda saat ini';
  static const String overtimeStatusFilter = 'Status';
  static const String overtimeMonthFilter = 'Bulan tahun';
  static const String overtimeHistoryTitle = 'Riwayat Lembur';
  static const String overtimeEmpty =
      'Tidak ada pengajuan lembur pada filter ini.';
  static const String overtimeAddRequest = 'Ajukan lembur';

  // Ajukan lembur
  static const String overtimeCreateTitle = 'Ajukan lembur baru';
  static const String overtimeCreateSubtitle =
      'Isi formulir pengajuan lembur Anda di bawah ini';
  static const String overtimeFormTitle = 'Formulir pengajuan lembur';
  static const String overtimeRequestDateLabel = 'Tanggal pengajuan';
  static const String overtimeAfterWorkLabel = 'Lembur setelah sift';
  static const String overtimeBeforeWorkLabel = 'Lembur sebelum sift';

  /// Still used by the detail page and the generated PDF document.
  static const String overtimeTitleLabel = 'Judul lembur';
  static const String overtimeTitleHint = 'Tulis judul lembur Anda';
  static const String overtimeFallbackTitle = 'Lembur';
  static const String overtimeBreakLabel = 'Istirahat';
  static const String overtimeReasonLabel = 'Alasan lembur';
  static const String overtimeReasonHint =
      'Tulis alasan lembur Anda secara lengkap';
  static const String overtimeHoursUnit = 'Jam';
  static const String overtimeMinutesUnit = 'Menit';
  static const String overtimeSubmit = 'Ajukan sekarang';
  static const String overtimePickerSave = 'Simpan';

  // Shared wheel picker (time / duration)
  static const String pickerHourUnit = 'Jam';
  static const String pickerMinuteUnit = 'Menit';
  static const String pickerSave = 'Simpan';
  static const String overtimeAttachmentTypes =
      'Format: PDF, PNG, JPG (Maks 5MB)';
  static const String overtimeInvalidBreak =
      'Durasi istirahat tidak boleh melebihi durasi lembur.';

  // Detail pengajuan lembur
  static const String overtimeDetailTitle = 'Detail pengajuan lembur';
  static const String overtimeDetailSubtitle =
      'Detail pengajuan lembur Anda saat ini';
  static const String overtimeDetailCardTitle = 'Pengajuan lembur';
  static const String overtimeInfoSection = 'Informasi pengajuan';
  static const String overtimeApprovalSection = 'Persetujuan pengajuan';
  static const String overtimeAttachmentSection = 'Lampiran pendukung';
  static const String overtimeDateRowLabel = 'Tanggal';
  static const String overtimeAfterScheduleRowLabel = 'Setelah sift';
  static const String overtimeBeforeScheduleRowLabel = 'Sebelum sift';
  static const String overtimeReasonRowLabel = 'Alasan lembur';
  static const String overtimeNoteSection = 'Catatan';
  static const String overtimeEmptyValue = '-';
  static const String overtimeDownload = 'Download';
  static const String overtimeNotFound = 'Pengajuan lembur tidak ditemukan.';
  static const String overtimePdfTitle = 'DETAIL PENGAJUAN LEMBUR';

  static String overtimePendingNote(String approver) =>
      'Menunggu persetujuan $approver';

  // Leave documents
  // Slip gaji
  static const String payslipPageTitle = 'Slip Gaji';
  static const String payslipPageSubtitle = 'Slip gaji Anda saat ini';
  static const String payslipDetailTitle = 'Detail slip gaji';
  static const String payslipDetailSubtitle = 'Detail slip gaji Anda saat ini';
  static const String payslipMonthFilter = 'Bulan tahun';
  static const String payslipHistoryTitle = 'Riwayat gaji';
  static const String payslipStatusReceived = 'Diterima';
  static const String payslipTotal = 'Total';
  static const String payslipNetTotal = 'Total gaji bersih';
  static const String payslipDownload = 'Download';
  static const String payslipEmpty = 'Tidak ada slip gaji pada periode ini.';
  static const String payslipNotFound = 'Slip gaji tidak ditemukan.';
  static const String payslipPasswordTitle = 'Konfirmasi password';
  static const String payslipPasswordBody =
      'Untuk menjaga keamanan data gaji, masukkan password Anda sebelum '
      'melihat riwayat gaji.';
  static const String payslipPasswordLabel = 'Password';
  static const String payslipPasswordHint = 'Masukkan password';
  static const String payslipPasswordCancel = 'Batal';
  static const String payslipPasswordConfirm = 'Konfirmasi';
  static const String payslipPasswordRequired = 'Password wajib diisi.';
  static const String payslipPasswordWrong = 'Password salah. Coba lagi.';
  static const String payslipPasswordUnavailable =
      'Password tidak tersedia. Silakan masuk kembali.';

  // Leave documents
  static const String leavePdfTitle = 'DETAIL PENGAJUAN CUTI';
  static const String leavePdfGenerated = 'Dibuat pada';

  /// Sunday-first abbreviations for the dashboard week strip.
  static const List<String> shortWeekdays = [
    'Min',
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
  ];

  // In-app notifications
  static const String notificationJustNow = 'Baru saja';

  static String notificationMinutesAgo(int minutes) => '$minutes menit lalu';

  static String notificationHoursAgo(int hours) => '$hours jam lalu';

  static String notificationTime(DateTime createdAt, DateTime now) {
    final difference = now.difference(createdAt);
    if (difference.inMinutes < 1) return notificationJustNow;
    if (difference.inMinutes < 60) {
      return notificationMinutesAgo(difference.inMinutes);
    }
    if (difference.inHours < 24) {
      return notificationHoursAgo(difference.inHours);
    }
    return formatDate(createdAt);
  }

  static const String otpNotificationTitle = 'Kode OTP dikirim';

  static String otpNotificationMessage(String code) =>
      'OTP kamu adalah $code. Kode ini berlaku selama 5 menit.';

  static const String otpResentNotificationTitle = 'Kode OTP baru dikirim';

  static String otpResentNotificationMessage(String code) =>
      'OTP baru kamu adalah $code. Kode ini berlaku selama 5 menit.';

  static const String resetNotificationTitle = 'Kata sandi berhasil diubah';

  static const String resetNotificationMessage =
      'Kamu berhasil mengganti kata sandi.';

  // Password reset
  static const String security = 'Keamanan';
  static const String resetPassword = 'Atur Ulang Kata Sandi';
  static const String resetPasswordSubtitle =
      'Buat kata sandi baru untuk akun Anda.';

  static String resetForAccount(String identifier) =>
      'Atur ulang kata sandi untuk $identifier.';

  static const String forgotPassword = 'Lupa Password?';
  static const String forgotPasswordTitle = 'Lupa Kata Sandi';
  static const String forgotPasswordSubtitle =
      'Masukkan nama pengguna atau email Anda. Kami akan mengirim kode OTP '
      'ke aplikasi ini.';
  static const String identifierLabel = 'Nama pengguna atau email';
  static const String identifierRequired = 'Masukkan nama pengguna atau email';
  static const String identifierInvalidEmail =
      'Masukkan alamat email yang valid';
  static const String sendOtp = 'Kirim Kode OTP';

  static const String otpTitle = 'Verifikasi OTP';
  static const String otpSubtitle =
      'Masukkan 6 digit kode OTP yang dikirim ke aplikasi ini.';
  static const String otpLabel = 'Kode OTP';
  static const String otpHint = '6 digit';
  static const String otpRequired = 'Masukkan 6 digit kode OTP.';
  static const String otpInvalid =
      'Kode OTP salah. Periksa kembali kode yang Anda terima.';
  static const String otpExpired =
      'Kode OTP sudah kedaluwarsa. Kirim ulang kode baru.';
  static const String otpTooManyAttempts =
      'Terlalu banyak percobaan. Kirim ulang kode baru.';
  static const String otpNoActiveRequest =
      'Sesi verifikasi tidak ditemukan. Mulai ulang proses.';
  static const String verifyOtp = 'Verifikasi';
  static const String resendOtp = 'Kirim ulang kode';
  static const String otpSimulationTitle = 'Simulasi OTP';
  static const String otpCodeExpired = 'Kode sudah kedaluwarsa';

  static String resendOtpIn(int seconds) => 'Kirim ulang dalam ${seconds}dtk';

  static String otpSentTo(String identifier) =>
      'Kode OTP dikirim untuk $identifier.';

  static String otpSimulationCode(String code) => 'Kode OTP Anda: $code';

  static String otpValidityHint(int minutes) =>
      'Kode berlaku $minutes menit dan hanya dapat digunakan sekali.';

  static String otpExpiresIn(String remaining) => 'Berlaku selama $remaining';

  static String otpSentNotification(String code) => 'OTP kamu adalah $code.';

  static String otpResentNotification(String code) =>
      'OTP baru kamu adalah $code.';

  static const String newPassword = 'Kata sandi baru';
  static const String confirmPassword = 'Konfirmasi kata sandi';
  static const String confirmPasswordRequired = 'Masukkan kembali kata sandi';
  static const String savePassword = 'Simpan Kata Sandi';
  static const String resetSimulationNote =
      'Mode simulasi: kata sandi ERP sebenarnya tidak diubah.';
  static const String resetSuccessTitle = 'Kata Sandi Berhasil Diubah';
  static const String resetSuccessMessage =
      'Kamu berhasil mengganti kata sandi.';
  static const String backToLogin = 'Kembali ke Masuk';
  static const String backToDashboard = 'Kembali ke Dasbor';

  // Peluang (opportunity)
  static const String opportunity = 'Peluang';
  static const String opportunityAdd = 'Tambah peluang';
  static const String opportunityHistoryTitle = 'Riwayat peluang';
  static const String opportunityHistorySubtitle =
      'Riwayat peluang penjualan Anda.';
  static const String opportunitySearchHint = 'Cari nama peluang atau mitra';
  static const String opportunityStatusFilter = 'Status';
  static const String opportunityPeriodFilter = 'Periode';
  static const String opportunityStatusAll = 'Semua';
  static const String opportunityStatusDraft = 'Draf';
  static const String opportunityStatusInProgress = 'Berjalan';
  static const String opportunityStatusWon = 'Berhasil';
  static const String opportunityStatusCancelled = 'Batal';
  static const String opportunityEstimatedRevenue = 'Perkiraan omzet';
  static const String opportunityCreated = 'Dibuat';
  static const String opportunityEmpty = 'Tidak ada peluang pada filter ini.';

  static const String opportunityCreateTitle = 'Peluang';
  static const String opportunityCreateSubtitle =
      'Lengkapi detail peluang penjualan Anda.';
  static const String opportunityEditTitle = 'Ubah peluang';
  static const String opportunityEditSubtitle =
      'Perbarui detail peluang penjualan Anda.';
  static const String opportunitySectionMain = 'Informasi utama';
  static const String opportunityNameLabel = 'Nama peluang';
  static const String opportunityNameHint = 'Masukkan nama peluang';
  static const String opportunityDocumentLabel = 'Nomor dokumen';
  static const String opportunityOrganizationLabel = 'Organisasi';
  static const String opportunityCurrencyLabel = 'Mata uang';
  static const String opportunityCurrencyHint = 'Pilih mata uang';
  static const String opportunityTargetDateLabel = 'Target selesai';
  static const String opportunityDatePlaceholder = 'DD/MM/YYYY';
  static const String opportunitySectionCustomer = 'Pelanggan & kontak';
  static const String opportunityPartnerLabel = 'Pelanggan';
  static const String opportunityPartnerHint = 'Cari mitra usaha';
  static const String opportunityContactLabel = 'Kontak';
  static const String opportunityContactHint = 'Pilih kontak';
  static const String opportunityPartnerCategoryLabel = 'Kategori mitra';
  static const String opportunityPartnerCategoryHint = 'Pilih kategori mitra';
  static const String opportunitySectionOwner = 'Penanggung jawab';
  static const String opportunityOwnerLabel = 'Penanggung jawab utama';
  static const String opportunityOwnerHint = 'Pilih penanggung jawab utama';
  static const String opportunityCoOwnerLabel = 'Penanggung jawab pendamping';
  static const String opportunityCoOwnerHint =
      'Pilih penanggung jawab pendamping';
  static const String opportunityStatusLabel = 'Status';
  static const String opportunityStatusHint = 'Pilih status';
  static const String opportunitySectionOther = 'Lainnya';
  static const String opportunityRevenueHint = 'Masukkan perkiraan omzet';
  static const String opportunityNotesLabel = 'Catatan';
  static const String opportunityNotesHint = 'Tambahkan catatan peluang';
  static const String opportunityCancel = 'Batal';
  static const String opportunitySave = 'Simpan';
  static const String opportunityRequired =
      'Lengkapi kolom wajib terlebih dahulu.';
  static const String opportunitySaved = 'Peluang berhasil disimpan.';
  static const String opportunityUpdated = 'Peluang berhasil diperbarui.';
  static const String opportunityDeleted = 'Peluang berhasil dihapus.';
  static const String opportunityActionFailed = 'Peluang gagal diperbarui.';
  static const String opportunityEdit = 'Ubah peluang';
  static const String opportunityDelete = 'Hapus peluang';
  static const String opportunityDeleteConfirmTitle = 'Hapus peluang?';
  static const String opportunityDeleteConfirmMessage =
      'Peluang beserta task di dalamnya akan dihapus dan tidak dapat '
      'dikembalikan.';
  static const String opportunityDeleteAction = 'Hapus';

  static const String opportunityPartnerCreateTitle = 'Pelanggan Baru';
  static const String opportunityPartnerCreateSubtitle =
      'Tambahkan data pelanggan baru.';
  static const String opportunityPartnerSectionData = 'Data mitra';
  static const String opportunityPartnerNameLabel = 'Nama';
  static const String opportunityPartnerNameHint = 'Masukkan nama mitra';
  static const String opportunityPartnerCodeLabel = 'Kode mitra';
  static const String opportunityPartnerCodeHint = 'Masukkan kode mitra';
  static const String opportunityPartnerTaxLabel = 'Nomor pajak';
  static const String opportunityPartnerTaxHint = 'Masukkan NPWP';
  static const String opportunityPartnerSectionContact = 'Kontrak mitra';
  static const String opportunityPhoneLabel = 'Telepon';
  static const String opportunityPhoneHint = 'Masukkan nomor telepon';
  static const String opportunityEmailLabel = 'Email';
  static const String opportunityEmailHint = 'Masukkan alamat surel';
  static const String opportunityAddressLabel = 'Alamat';
  static const String opportunityAddressHint = 'Masukkan alamat lengkap';
  static const String opportunityPartnerSaved = 'Pelanggan baru ditambahkan.';

  static const String opportunityContactCreateTitle = 'Kontak';
  static const String opportunityContactCreateSubtitle =
      'Tambahkan kontak pelanggan baru.';
  static const String opportunityContactSectionData = 'Data kontak';
  static const String opportunityContactNameLabel = 'Nama';
  static const String opportunityContactNameHint = 'Masukkan nama lengkap';
  static const String opportunityContactPartnerLabel = 'Mitra usaha';
  static const String opportunityContactPartnerHint = 'Pilih mitra usaha';
  static const String opportunityContactPositionLabel = 'Jabatan';
  static const String opportunityContactPositionHint = 'Masukkan jabatan';
  static const String opportunityContactSectionContact = 'Kontak';
  static const String opportunityContactEmpty =
      'Belum ada kontak untuk mitra ini.';
  static const String opportunityContactSaved = 'Kontak baru ditambahkan.';

  // Peluang detail and its tasks
  static const String opportunityDetailTitle = 'Detail peluang';
  static const String opportunityDetailSubtitle = 'Rincian peluang penjualan';
  static const String opportunityInfoSection = 'Informasi utama';
  static const String opportunityCustomerSection = 'Pelanggan dan kontak';
  static const String opportunityOwnerSection = 'Penanggung jawab';
  static const String opportunityNotesSection = 'Catatan';
  static const String opportunityNotFound = 'Peluang tidak ditemukan.';
  static const String opportunityBackToHistory = 'Kembali ke riwayat';

  static const String opportunityTaskSectionTitle = 'Riwayat Task';
  static const String opportunityTaskAdd = 'Tambah';
  static const String opportunityTaskEmpty = 'Belum ada task.';
  static const String opportunityTaskTableTitle = 'Judul task';
  static const String opportunityTaskTableStatus = 'Status';
  static const String opportunityTaskTableType = 'Tipe';
  static const String opportunityTaskTableAssignee = 'Penanggung jawab';
  static const String opportunityTaskTableStart = 'Tanggal mulai';
  static const String opportunityTaskTableEnd = 'Tanggal selesai';
  static const String opportunityTaskTableAction = 'Aksi';

  static const String opportunityTaskCreateTitle = 'Tambah Task';
  static const String opportunityTaskCreateSubtitle =
      'Isi formulir tambah task Anda di bawah ini.';
  static const String opportunityTaskEditTitle = 'Ubah Task';
  static const String opportunityTaskEditSubtitle =
      'Perbarui detail task Anda di bawah ini.';
  static const String opportunityTaskFormMainSection = 'Informasi utama';
  static const String opportunityTaskFormDetailSection = 'Detail Tambahan';
  static const String opportunityTaskOrganizationLabel = 'Organisasi';
  static const String opportunityTaskDocumentLabel = 'Nomor dokumen';
  static const String opportunityTaskTypeLabel = 'Tipe';
  static const String opportunityTaskTypePhone = 'Telepon';
  static const String opportunityTaskTypeMeeting = 'Meeting';
  static const String opportunityTaskTypeTask = 'Tugas';
  static const String opportunityTaskStartLabel = 'Tanggal mulai';
  static const String opportunityTaskStatusLabel = 'Status';
  static const String opportunityTaskStatusPlanned = 'Rencana';
  static const String opportunityTaskStatusInProgress = 'Proses';
  static const String opportunityTaskStatusCompleted = 'Selesai';
  static const String opportunityTaskUserLabel = 'Pengguna';
  static const String opportunityTaskUserHint = 'Pilih pengguna';
  static const String opportunityTaskPicLabel = 'PIC';
  static const String opportunityTaskPicHint = 'Pilih PIC';
  static const String opportunityTaskTitleLabel = 'Judul';
  static const String opportunityTaskTitleHint = 'Masukkan judul task';
  static const String opportunityTaskOpportunityLabel = 'Opportunity';
  static const String opportunityTaskOpportunityHint = 'Pilih peluang';
  static const String opportunityTaskTimeLabel = 'Jam mulai';
  static const String opportunityTaskTimeSuffix = 'WIB';
  static const String opportunityTaskTargetLabel = 'Target selesai';
  static const String opportunityTaskReminderLabel = 'Pengingat';
  static const String opportunityTaskReminderHint = 'Contoh: 15 menit';
  static const String opportunityTaskDurationLabel = 'Durasi';
  static const String opportunityTaskDurationHint = 'Contoh: 30 menit';
  static const String opportunityTaskDescriptionLabel = 'Deskripsi';
  static const String opportunityTaskDescriptionHint =
      'Tuliskan langkah berikutnya untuk peluang ini.';
  static const String opportunityTaskSubmit = 'Buat Task';
  static const String opportunityTaskSaveChanges = 'Simpan Perubahan';
  static const String opportunityTaskRequired = 'Lengkapi kolom wajib task.';
  static const String opportunityTaskDateInvalid =
      'Tanggal selesai tidak boleh sebelum tanggal mulai.';
  static const String opportunityTaskSaved = 'Task berhasil ditambahkan.';
  static const String opportunityTaskUpdated = 'Task berhasil diperbarui.';
  static const String opportunityTaskDeleted = 'Task berhasil dihapus.';
  static const String opportunityTaskCompleted = 'Task ditandai selesai.';
  static const String opportunityTaskActionFailed = 'Task gagal diperbarui.';

  static const String opportunityTaskEdit = 'Ubah task';
  static const String opportunityTaskDelete = 'Hapus task';
  static const String opportunityTaskComplete = 'Tandai selesai';
  static const String opportunityTaskDeleteConfirmTitle = 'Hapus task?';
  static const String opportunityTaskDeleteConfirmMessage =
      'Task yang dihapus tidak dapat dikembalikan.';
  static const String opportunityTaskCompleteConfirmTitle = 'Selesaikan task?';
  static const String opportunityTaskCompleteConfirmMessage =
      'Task akan ditandai selesai.';

  static const String opportunityTaskDetailTitle = 'Detail task';
  static const String opportunityTaskDetailSubtitle = 'Rincian task peluang';
  static const String opportunityTaskDetailAdditional = 'Detail tambahan';
  static const String opportunityTaskDescriptionSection = 'Deskripsi';
  static const String opportunityTaskNotFound = 'Task tidak ditemukan.';

  // Procurement (Purchase Request & Purchase Order)
  static const String purchaseStatusAll = 'Semua';
  static const String purchaseStatusDraft = 'Draf';
  static const String purchaseStatusInProgress = 'Diproses';
  static const String purchaseStatusCompleted = 'Selesai';
  static const String purchaseStatusCancelled = 'Dibatalkan';
  static const String purchaseStatusFilter = 'Status';
  static const String purchasePeriodFilter = 'Periode';
  static const String purchaseProductCountLabel = 'Jumlah produk';
  static const String purchaseDocumentNumberLabel = 'Nomor dokumen';
  static const String purchaseRequesterLabel = 'Pemohon';
  static const String purchaseAutoFilledHint =
      'Nomor dokumen dan pemohon diisi otomatis.';
  static const String purchaseDescriptionLabel = 'Deskripsi';
  static const String purchaseDescriptionHint = 'Masukkan deskripsi permintaan';
  static const String purchaseNeededDateLabel = 'Tanggal dibutuhkan';
  static const String purchaseDatePlaceholder = 'DD/MM/YYYY';
  static const String purchaseSectionMain = 'Informasi utama';
  static const String purchaseSectionRequestedProducts = 'Produk yang diminta';
  static const String purchaseProductLabel = 'Produk';
  static const String purchaseQuantityLabel = 'Jumlah';
  static const String purchaseAddProduct = 'Tambah produk';
  static const String purchaseSaveDraft = 'Simpan draf';
  static const String purchaseRequired =
      'Lengkapi kolom wajib terlebih dahulu.';
  static const String purchaseActionFailed =
      'Permintaan pembelian gagal diperbarui.';
  static const String purchaseEdit = 'Ubah';
  static const String purchaseDelete = 'Hapus';
  static const String purchaseBackToList = 'Kembali ke riwayat';

  static String purchaseProductCount(int count) => '$count produk';

  // Purchase Request
  static const String purchaseRequestPageTitle = 'Purchase Request';
  static const String purchaseRequestPageSubtitle =
      'Lihat dan buat permintaan pembelian Anda.';
  static const String purchaseRequestSearchHint =
      'Cari nomor atau deskripsi permintaan';
  static const String purchaseRequestEmpty =
      'Tidak ada permintaan pada filter ini.';
  static const String purchaseRequestCreateButton = 'Buat permintaan';
  static const String purchaseRequestCreateTitle = 'Purchase Request Baru';
  static const String purchaseRequestCreateSubtitle =
      'Isi formulir permintaan pembelian Anda.';
  static const String purchaseRequestEditTitle = 'Ubah Purchase Request';
  static const String purchaseRequestEditSubtitle =
      'Perbarui formulir permintaan pembelian Anda.';
  static const String purchaseRequestSaved =
      'Permintaan pembelian berhasil disimpan.';
  static const String purchaseRequestUpdated =
      'Permintaan pembelian berhasil diperbarui.';
  static const String purchaseRequestDeleted =
      'Permintaan pembelian berhasil dihapus.';
  static const String purchaseRequestDeleteConfirmTitle = 'Hapus permintaan?';
  static const String purchaseRequestDeleteConfirmMessage =
      'Permintaan pembelian beserta produk di dalamnya akan dihapus dan '
      'tidak dapat dikembalikan.';
  static const String purchaseRequestDetailTitle = 'Detail Purchase Request';
  static const String purchaseRequestDetailSubtitle =
      'Rincian permintaan pembelian Anda.';
  static const String purchaseRequestNotFound =
      'Permintaan pembelian tidak ditemukan.';

  // Product picker
  static const String purchaseProductPickerTitle = 'Pilih Produk';
  static const String purchaseProductPickerSubtitle =
      'Pilih produk dari master data produk.';
  static const String purchaseProductSearchHint = 'Cari nama atau kode produk';
  static const String purchaseProductListTitle = 'Daftar produk';
  static const String purchaseProductPickerSelect = 'Pilih produk';
  static const String purchaseProductEmpty = 'Produk tidak ditemukan.';

  // Date picker
  static const String purchaseDatePickerTitle = 'Pilih Tanggal';
  static const String purchaseDatePickerSubtitle =
      'Tentukan kapan barang dibutuhkan.';
  static const String purchaseDatePickerSelect = 'Pilih tanggal';
  static const String purchasePreviousMonth = 'Bulan sebelumnya';
  static const String purchaseNextMonth = 'Bulan berikutnya';

  // Purchase Order
  static const String purchaseOrderPageTitle = 'Purchase Order';
  static const String purchaseOrderPageSubtitle =
      'Lihat pesanan pembelian dari ESI ERP.';
  static const String purchaseOrderSearchHint =
      'Cari nomor PO atau nama vendor';
  static const String purchaseOrderEmpty = 'Tidak ada pesanan pada filter ini.';
  static const String purchaseOrderReadOnly = 'Hanya lihat';
  static const String purchaseOrderReadOnlyListNote =
      'Pesanan dibuat dan dikelola di ESI ERP.';
  static const String purchaseOrderReadOnlyDetailNote =
      'Pesanan ini hanya dapat diubah di ESI ERP.';
  static const String purchaseOrderDateLabel = 'Tanggal pesanan';
  static const String purchaseDeliveryDateLabel = 'Jadwal pengiriman';
  static const String purchaseVendorLabel = 'Vendor';
  static const String purchaseOrderItemsSection = 'Item pesanan';
  static const String purchaseOrderLineLabel = 'Baris';
  static const String purchaseOrderDetailTitle = 'Detail Purchase Order';
  static const String purchaseOrderDetailSubtitle =
      'Rincian pesanan pembelian dari ESI ERP.';
  static const String purchaseOrderNotFound =
      'Pesanan pembelian tidak ditemukan.';

  static String formatCountdown(Duration duration) {
    final totalSeconds = duration.inSeconds < 0 ? 0 : duration.inSeconds;
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  static const List<String> _months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  /// Three-letter months for the compact approval stamp, e.g. `Nov`.
  static const List<String> _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static const List<String> _weekdays = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static String formatDate(DateTime date) =>
      '${date.day} ${_months[date.month - 1]} ${date.year}';

  /// Compact date with a three-letter month, e.g. `23 Okt 2026`.
  static String formatDateShort(DateTime date) =>
      '${date.day} ${_shortMonths[date.month - 1]} ${date.year}';

  /// Same as [formatDate] prefixed with the full weekday, e.g.
  /// `Senin, 26 Oktober 2026`.
  static String formatDateWithWeekday(DateTime date) =>
      '${_weekdays[date.weekday - 1]}, ${formatDate(date)}';

  /// Full month and year for the leave filter, e.g. `November 2026`.
  static String formatMonthYearLong(DateTime date) =>
      '${_months[date.month - 1]} ${date.year}';

  /// Indonesian month name for the month/year picker, 1-based.
  static String monthName(int month) => _months[(month - 1).clamp(0, 11)];

  /// Inclusive date range used by the leave cards, e.g.
  /// `4 November 2026 - 6 November 2026`.
  static String formatDateRange(DateTime start, DateTime end) =>
      '${formatDate(start)} - ${formatDate(end)}';

  /// Indonesian rupiah without decimals, e.g. `Rp 7,850,000`.
  static String formatRupiah(int amount) => 'Rp ${formatAmount(amount)}';

  /// Just the grouped number, e.g. `7,850,000`, so a page can align the `Rp`
  /// and the value in separate columns.
  static String formatAmount(int amount) {
    final digits = amount.abs().toString();
    final buffer = StringBuffer();
    for (var index = 0; index < digits.length; index++) {
      if (index > 0 && (digits.length - index) % 3 == 0) buffer.write(',');
      buffer.write(digits[index]);
    }
    return '${amount < 0 ? '-' : ''}$buffer';
  }

  /// Numeric date used by the leave form, e.g. `26/10/2026`.
  static String formatDateNumeric(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';

  /// Date and time for approval stamps, e.g. `26 Oktober 2026, 10:15`.
  static String formatDateTime(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '${formatDate(date)}, $hour:$minute';
  }

  /// Clock only, e.g. `08:15`, used by the attendance rows.
  static String formatClock(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  /// Approval row format, e.g. `10:15 - 26 Oktober 2026`.
  static String formatTimeDate(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$hour:$minute - ${formatDate(date)}';
  }

  /// Compact approval row format with a three-letter month, e.g.
  /// `10:15 - 26 Okt 2026`.
  static String formatTimeDateShort(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    final month = _shortMonths[date.month - 1];
    return '$hour:$minute - ${date.day} $month ${date.year}';
  }

  // Errors
  static const String offline =
      'Anda tampaknya sedang offline. Periksa koneksi Anda.';
  static const String timeout =
      'Server terlalu lama merespons. Silakan coba lagi.';
  static const String sessionExpired =
      'Sesi Anda telah berakhir. Silakan masuk kembali.';
  static const String notFound = 'Data yang diminta sudah tidak tersedia.';
  static const String cacheUnreadable = 'Data tersimpan tidak dapat dibaca.';
  static const String unknown = 'Terjadi kesalahan. Silakan coba lagi.';
  static const String badCertificate =
      'Sertifikat server tidak dapat diverifikasi.';
  static const String requestCancelled = 'Permintaan dibatalkan.';
  static const String connectionFailed =
      'Tidak dapat menjangkau server. Periksa koneksi Anda.';

  static String serverError(int status) =>
      'Server mengembalikan kesalahan ($status).';

  // Diagnostics — the in-app log viewer on the login screen
  static const String logTitle = 'Log aplikasi';
  static const String logEmpty = 'Belum ada log.';
  static const String logUnavailable =
      'Penyimpanan log tidak tersedia di perangkat ini.';
  static const String logCopy = 'Salin';
  static const String logExport = 'Ekspor';
  static const String logClear = 'Hapus';
  static const String logCopied = 'Log disalin ke clipboard.';
  static const String logExported = 'Log diekspor.';
  static const String logExportFailed = 'Gagal mengekspor log.';
  static const String logCleared = 'Log dihapus.';
}
