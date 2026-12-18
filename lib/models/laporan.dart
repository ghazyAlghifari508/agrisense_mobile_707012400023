import 'sensor.dart';
import 'user.dart';

/// Model data laporan kondisi sensor lengkap dengan relasi Sensor dan User.
class Laporan {
  const Laporan({
    required this.id,
    required this.userId,
    required this.sensorId,
    required this.deskripsiLaporan,
    this.namaFile,
    this.fileUrl,
    this.sensor,
    this.user,
    this.createdAt,
  });

  factory Laporan.fromJson(Map<String, dynamic> json) {
    return Laporan(
      id: _asInt(json['id']) ?? 0,
      userId: _asInt(json['user_id']) ?? 0,
      sensorId: _asInt(json['sensor_id']) ?? 0,
      deskripsiLaporan: json['deskripsi_laporan']?.toString() ?? '',
      namaFile: json['nama_file']?.toString(),
      fileUrl: json['file_url']?.toString(),
      sensor: json['sensor'] is Map
          ? Sensor.fromJson(Map<String, dynamic>.from(json['sensor'] as Map))
          : null,
      user: json['user'] is Map
          ? User.fromJson(Map<String, dynamic>.from(json['user'] as Map))
          : null,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }

  /// Merekonstruksi model Laporan beserta relasinya dari satu baris SQLite `laporan`.
  factory Laporan.fromMap(Map<String, dynamic> map) {
    final sId = _asInt(map['sensor_id']) ?? 0;
    final uId = _asInt(map['user_id']) ?? 0;
    final sNama = map['sensor_nama_sensor']?.toString();
    final sLokasi = map['sensor_lokasi_lahan']?.toString();
    final sJenis = map['sensor_jenis_sensor']?.toString();
    final uName = map['user_name']?.toString();

    return Laporan(
      id: _asInt(map['id']) ?? 0,
      userId: uId,
      sensorId: sId,
      deskripsiLaporan: map['deskripsi_laporan']?.toString() ?? '',
      namaFile: map['nama_file']?.toString(),
      fileUrl: map['file_url']?.toString(),
      sensor: (sNama != null || sLokasi != null)
          ? Sensor(
              id: sId,
              namaSensor: sNama ?? '',
              jenisSensor: sJenis ?? '',
              lokasiLahan: sLokasi ?? '',
            )
          : null,
      user: uName != null ? User(id: uId, name: uName) : null,
      createdAt: DateTime.tryParse(map['created_at']?.toString() ?? ''),
    );
  }

  final int id;
  final int userId;
  final int sensorId;
  final String deskripsiLaporan;
  final String? namaFile;
  final String? fileUrl;
  final Sensor? sensor;
  final User? user;
  final DateTime? createdAt;

  Map<String, dynamic> toMap() => {
        'id': id,
        'user_id': userId,
        'sensor_id': sensorId,
        'deskripsi_laporan': deskripsiLaporan,
        'nama_file': namaFile,
        'file_url': fileUrl,
        'sensor_nama_sensor': sensor?.namaSensor,
        'sensor_lokasi_lahan': sensor?.lokasiLahan,
        'sensor_jenis_sensor': sensor?.jenisSensor,
        'user_name': user?.name,
        'created_at': createdAt?.toIso8601String(),
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'sensor_id': sensorId,
        'deskripsi_laporan': deskripsiLaporan,
        'nama_file': namaFile,
        'file_url': fileUrl,
        'sensor': sensor?.toJson(),
        'user': user?.toJson(),
        'created_at': createdAt?.toIso8601String(),
      };

  static int? _asInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }
}
