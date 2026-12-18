import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// Berkas bukti yang dipilih oleh pengguna beserta validasi format & ukuran.
class PickedEvidenceFile {
  const PickedEvidenceFile({
    required this.name,
    required this.sizeBytes,
    this.path,
    this.bytes,
  });

  final String name;
  final int sizeBytes;
  final String? path;
  final Uint8List? bytes;

  String get extension {
    final idx = name.lastIndexOf('.');
    if (idx < 0 || idx == name.length - 1) return '';
    return name.substring(idx + 1).toLowerCase();
  }

  String get formattedSize {
    if (sizeBytes >= 1024 * 1024) {
      return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }
    if (sizeBytes >= 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '$sizeBytes B';
  }
}

/// Layanan pemilihan dan validasi file bukti laporan (`jpg`, `png`, `pdf`, maks 2 MB).
class FilePickerService {
  static const List<String> allowedExtensions = ['jpg', 'jpeg', 'png', 'pdf'];
  static const int maxFileBytes = 2 * 1024 * 1024; // 2 MB

  /// Hook opsional untuk pengujian widget otomatis tanpa dialog OS.
  static Future<PickedEvidenceFile?> Function()? testOverride;

  static Future<PickedEvidenceFile?> pickEvidenceFile() async {
    if (testOverride != null) {
      return testOverride!();
    }

    final file = await FilePicker.pickFile();
    if (file == null) return null;

    Uint8List? bytes;
    try {
      bytes = await file.readAsBytes();
    } catch (_) {}

    int size = bytes?.length ?? 0;
    if (size == 0) {
      size = await file.length() ?? 0;
    }
    if (size == 0 && file.path != null) {
      final f = File(file.path!);
      if (await f.exists()) {
        size = await f.length();
      }
    }

    return PickedEvidenceFile(
      name: file.name,
      sizeBytes: size,
      path: file.path,
      bytes: bytes,
    );
  }

  /// Memvalidasi ekstensi dan ukuran file bukti sebelum dikirim ke API.
  static String? validateEvidenceFile(PickedEvidenceFile file) {
    if (!allowedExtensions.contains(file.extension)) {
      return 'Format file tidak didukung. Gunakan file jpg, png, atau pdf.';
    }
    if (file.sizeBytes > maxFileBytes) {
      return 'Ukuran file terlalu besar (${file.formattedSize}). Maksimal 2 MB.';
    }
    return null;
  }
}
