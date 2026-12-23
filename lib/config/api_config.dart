class ApiConfig {
  /// Select with `--dart-define=API_TARGET=local` or `ngrok`.
  static const String target = String.fromEnvironment(
    'API_TARGET',
    defaultValue: 'local',
  );

  /// Override for the local backend, e.g. a LAN IP when using a physical phone.
  static const String _localOrigin = String.fromEnvironment(
    'API_LOCAL_ORIGIN',
    defaultValue: 'http://192.168.1.9:8000',
  );

  /// The public tunnel points to the same Laravel container as the admin site.
  static const String _ngrokOrigin = String.fromEnvironment(
    'API_NGROK_ORIGIN',
    defaultValue: 'https://gazing-slobbery-joyfully.ngrok-free.dev',
  );

  static const String origin = target == 'ngrok' ? _ngrokOrigin : _localOrigin;

  static const String baseUrl = '$origin/api';
  static const String storageBase = '$origin/storage';

  static Map<String, String> imageRequestHeaders(String imageUrl) {
    final imageUri = Uri.tryParse(imageUrl);
    final originUri = Uri.parse(origin);
    if (target != 'ngrok' ||
        imageUri == null ||
        imageUri.scheme != originUri.scheme ||
        imageUri.host != originUri.host ||
        imageUri.port != originUri.port) {
      return const {};
    }
    return const {'ngrok-skip-browser-warning': 'true'};
  }

  /// URL gambar melalui route Laravel yang membaca file dari disk public
  static String storageImageUrl(String path) {
    var imagePath = path.trim();
    final uri = Uri.tryParse(imagePath);

    if (uri != null && uri.hasAuthority) {
      final segments = uri.pathSegments;
      final routeIndex = segments.indexOf('storage-image');
      final storageIndex = segments.indexOf('storage');

      if (routeIndex >= 0) {
        imagePath = segments.skip(routeIndex + 1).join('/');
      } else if (storageIndex >= 0) {
        imagePath = segments.skip(storageIndex + 1).join('/');
      } else {
        // URL gambar dari host lain tetap digunakan apa adanya
        return imagePath;
      }
    }

    imagePath = imagePath.replaceFirst(RegExp(r'^/+'), '');
    imagePath = imagePath.replaceFirst(RegExp(r'^(api/)?storage-image/'), '');
    imagePath = imagePath.replaceFirst(RegExp(r'^storage/'), '');

    return '$baseUrl/storage-image/${Uri.encodeComponent(imagePath).replaceAll('%2F', '/')}';
  }

  static const String login = '$baseUrl/auth/login';
  static const String refreshToken = '$baseUrl/auth/refresh';
  static const String register = '$baseUrl/auth/register';
  static const String verifyOtp = '$baseUrl/auth/register/verify-otp';
  static const String resendOtp = '$baseUrl/auth/register/resend-otp';
  static const String verifyKtm = '$baseUrl/auth/register/verify-ktm';
  static const String completeRegistration = '$baseUrl/auth/register/complete';

  static const String kategori = '$baseUrl/kategori';
  static String kategoriDetail(int id) => '$kategori/$id';
  static const String produk = '$baseUrl/produk';
  static String chatProduk(int id) => '$produk/$id/chat';
  static const String produkPenjual = '$baseUrl/seller/produk';
  static const String pendapatanPenjual = '$baseUrl/penjual/pendapatan';
  static String hapusProdukPenjual(int id) => '$produkPenjual/$id';
  static String perbaruiProdukPenjual(int id) => '$produkPenjual/$id';
  static const String pesanan = '$baseUrl/pesanan';
  static const String pesananMasuk = '$pesanan/masuk';
  static const String riwayatPesanan = '$pesanan/riwayat';
  static String pesananDetail(int id) => '$pesanan/$id';
  static String terimaPesanan(int id) => '$pesanan/$id/terima';
  static String tolakPesanan(int id) => '$pesanan/$id/tolak';
  static String siapCodPesanan(int id) => '$pesanan/$id/siap-cod';
  static String batalkanPesanan(int id) => '$pesanan/$id/batalkan';
  static String konfirmasiSelesaiPesanan(int id) =>
      '$pesanan/$id/konfirmasi-selesai';
  static String buktiPembayaranPesanan(int id) =>
      '$pesanan/$id/bukti-pembayaran';
  static String jadwalCod(int id) => '$pesanan/$id/jadwal-cod';
  static String batalkanJadwalCod(int id) => '$pesanan/$id/jadwal-cod/batalkan';
  static String mulaiChatPesanan(int id) => '$pesanan/$id/chat';
  static const String percakapan = '$baseUrl/percakapan';
  static const String notifikasi = '$baseUrl/notifikasi';
  static const String notifikasiDeviceToken = '$notifikasi/device-token';
  static const String tandaiSemuaNotifikasiDibaca = '$notifikasi/dibaca-semua';
  static String tandaiNotifikasiDibaca(int id) => '$notifikasi/$id/dibaca';
  static String detailPercakapan(int id) => '$percakapan/$id';
  static String kirimPesanPercakapan(int id) => '$percakapan/$id/pesan';
  static String pelacakanPesanan(int id) => '$pesanan/$id/pelacakan';
  static String ulasanPesanan(int id) => '$pesanan/$id/ulasan';
  static String ulasanPenjual(int id) => '$baseUrl/penjual/$id/ulasan';
  static String konfirmasiPembayaranPesanan(int id) =>
      '$pesanan/$id/konfirmasi-pembayaran';

  static const String forgotPassword = '$baseUrl/auth/forgot-password';
  static const String forgotVerifyOtp = '$baseUrl/auth/verify-otp';
  static const String forgotResendOtp = '$baseUrl/auth/resend-otp';
  static const String forgotResetPassword = '$baseUrl/auth/reset-password';

  static const String me = '$baseUrl/auth/me';
  static const String switchMode = '$baseUrl/auth/switch-mode';
  static const String logout = '$baseUrl/auth/logout';
  static const String searchHistory = '$baseUrl/riwayat-pencarian';
  static String searchHistoryItem(int id) => '$searchHistory/$id';
  static const String aiHelpChat = '$baseUrl/help/ai-chat';
  static const String changePassword = '$baseUrl/auth/password';
  static const String profilePhoto = '$baseUrl/auth/profile/photo';
  static const String profile = '$baseUrl/auth/profile';
}
