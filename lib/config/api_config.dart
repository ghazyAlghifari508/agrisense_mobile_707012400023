/// Konfigurasi alamat REST API AgriSense.
/// Tidak menggunakan localhost agar dapat diakses dari HP atau Emulator Android.
class ApiConfig {
  /// Gunakan `http://10.0.2.2:8000/api` untuk Android Emulator,
  /// atau IP jaringan komputer server (mis. `http://192.168.1.15:8000/api`) pada perangkat fisik.
  static const String baseUrl = 'http://10.0.2.2:8000/api';

  /// Batas waktu permintaan HTTP sesuai ketentuan modul (10 detik).
  static const Duration timeout = Duration(seconds: 10);

  /// Mengonversi URL relatif `/storage/...` atau `localhost` menjadi host yang valid.
  static String resolveUrl(String? rawUrl) {
    if (rawUrl == null || rawUrl.trim().isEmpty) return '';
    final url = rawUrl.trim();
    final apiUri = Uri.parse(baseUrl);
    final origin = '${apiUri.scheme}://${apiUri.authority}';
    if (url.startsWith('/')) {
      return '$origin$url';
    }
    return url
        .replaceFirst('http://127.0.0.1:8000', origin)
        .replaceFirst('http://localhost:8000', origin)
        .replaceFirst('http://localhost', origin);
  }
}
