/// 🌐 Konfigurasi API Terpusat
/// Ubah [baseUrl] di sini saja jika IP/server berubah.
class ApiConfig {
  // ✅ Ganti IP di sini jika pindah jaringan atau deploy ke server
  static const String baseUrl = 'http://192.168.18.20:5000';

  // --- Endpoint Auth ---
  static const String googleLogin = '$baseUrl/api/google-login';
  static const String login = '$baseUrl/api/login';
  static const String register = '$baseUrl/api/register';
  static const String verifyOtp = '$baseUrl/api/verify-otp';
  static const String resendOtp = '$baseUrl/api/resend-otp';

  // --- Endpoint Profil ---
  static const String updateProfilDasar = '$baseUrl/api/update-profil-dasar';
  static const String gantiPassword = '$baseUrl/api/ganti-password';

  // --- Endpoint Riwayat Medis ---
  static const String updateRiwayatMedis = '$baseUrl/api/update-riwayat-medis';

  // --- Endpoint Analitik ---
  static String analitik(String userId) => '$baseUrl/api/analitik/$userId';
  static const String predictRisk = '$baseUrl/api/predict-risk';

  // --- Endpoint Guard Mode ---
  static const String guardModeEvaluate = '$baseUrl/api/guard-mode/evaluate';
}
