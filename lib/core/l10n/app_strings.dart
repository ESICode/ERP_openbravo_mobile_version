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
  static const String exit = 'Keluar';
  static const String tryAgain = 'Coba lagi';
  static const String pageNotFound = 'Halaman tidak ditemukan';
  static const String menu = 'Menu';
  static const String notifications = 'Notifikasi';
  static const String seeAll = 'Lihat semua';

  // Login
  static const String loginSubtitle = 'Masuk dengan akun ERP Anda';
  static const String username = 'Nama pengguna';
  static const String password = 'Kata sandi';
  static const String signIn = 'Masuk';
  static const String usernameRequired = 'Masukkan nama pengguna';
  static const String passwordRequired = 'Masukkan kata sandi';
  static const String showPassword = 'Tampilkan kata sandi';
  static const String hidePassword = 'Sembunyikan kata sandi';
  static const String invalidCredentials =
      'Nama pengguna atau kata sandi salah.';

  // Exit / sign out
  static const String exitTitle = 'Keluar dari ESI ERP?';
  static const String exitMessage = 'Apakah Anda ingin menutup aplikasi?';
  static const String stay = 'Tetap di sini';
  static const String signOutTitle = 'Keluar?';
  static const String signOutMessage =
      'Sesi dan kredensial yang tersimpan di perangkat ini akan dihapus.';
  static const String signOut = 'Keluar';

  // Account / profile
  static const String myProfile = 'Profil Saya';
  static const String settings = 'Pengaturan';
  static const String displayName = 'Nama tampilan';
  static const String organization = 'Organisasi';
  static const String userId = 'ID Pengguna';

  static String signedInAs(String username) => 'Masuk sebagai @$username';

  // Settings
  static const String appearance = 'Tampilan';
  static const String system = 'Sistem';
  static const String light = 'Terang';
  static const String dark = 'Gelap';
  static const String about = 'Tentang';
  static const String authMode = 'Mode autentikasi';
  static const String version = 'Versi 1.0.0';

  // Dashboard
  static String welcomeBack(String name) => 'Selamat datang kembali, $name!';
  static const String checkInReminder = 'Jangan lupa absen hari ini!';
  static const String statusIncomplete = 'Status: Belum lengkap';
  static const String clockIn = 'Absen Masuk';
  static const String clockOut = 'Absen Keluar';
  static const String totalWorkDays = 'Total Hari Kerja';
  static const String leaveBalance = 'Saldo Cuti';
  static const String pendingTasks = 'Tugas Tertunda';
  static const String workHours = 'Jam Kerja';
  static const String leaveRequest = 'Pengajuan Cuti';
  static const String attendance = 'Kehadiran';
  static const String overtime = 'Lembur';
  static const String activity = 'Aktivitas';
  static const String manualAttendance = 'Absen Manual';
  static const String announcements = 'Pengumuman';
  static const String calendar = 'Kalender';
  static const String profile = 'Profil';
  static const String recentActivity = 'Aktivitas Terbaru';
  static const String announcementLabel = 'PENGUMUMAN';
  static const String noNotifications = 'Belum ada notifikasi baru.';
  static const String featureComingSoon = 'Fitur ini belum tersedia.';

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

  static const String forgotPassword = 'Lupa kata sandi?';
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
  static const String passwordMinLength = 'Kata sandi minimal 8 karakter';
  static const String confirmPasswordRequired = 'Masukkan kembali kata sandi';
  static const String passwordMismatch = 'Konfirmasi kata sandi tidak cocok';
  static const String savePassword = 'Simpan Kata Sandi';
  static const String resetSimulationNote =
      'Mode simulasi: kata sandi ERP sebenarnya tidak diubah.';
  static const String resetSuccessTitle = 'Kata Sandi Berhasil Diubah';
  static const String resetSuccessMessage =
      'Kamu berhasil mengganti kata sandi.';
  static const String backToLogin = 'Kembali ke Masuk';
  static const String backToDashboard = 'Kembali ke Dasbor';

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

  static String formatDate(DateTime date) =>
      '${date.day} ${_months[date.month - 1]} ${date.year}';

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
}
