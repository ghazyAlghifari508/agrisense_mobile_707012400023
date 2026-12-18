/// Daftar pilihan jenis sensor resmi AgriSense Kabupaten Bandung.
const List<String> sensorTypes = [
  'kelembapan tanah',
  'suhu',
  'pH',
  'curah hujan',
];

/// Model data sensor pertanian sesuai spesifikasi modul.
class Sensor {
  const Sensor({
    required this.id,
    required this.namaSensor,
    required this.jenisSensor,
    required this.lokasiLahan,
    this.deskripsi,
    this.ambangBatas,
    this.createdAt,
  });

  factory Sensor.fromJson(Map<String, dynamic> json) {
    return Sensor(
      id: _asInt(json['id']) ?? 0,
      namaSensor: json['nama_sensor']?.toString() ?? '',
      jenisSensor: json['jenis_sensor']?.toString() ?? '',
      lokasiLahan: json['lokasi_lahan']?.toString() ?? '',
      deskripsi: json['deskripsi']?.toString(),
      ambangBatas: _asInt(json['ambang_batas']),
      createdAt: _asDate(json['created_at']),
    );
  }

  factory Sensor.fromMap(Map<String, dynamic> map) => Sensor.fromJson(map);

  final int id;
  final String namaSensor;
  final String jenisSensor;
  final String lokasiLahan;
  final String? deskripsi;
  final int? ambangBatas;
  final DateTime? createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'nama_sensor': namaSensor,
        'jenis_sensor': jenisSensor,
        'lokasi_lahan': lokasiLahan,
        'deskripsi': deskripsi,
        'ambang_batas': ambangBatas,
        'created_at': createdAt?.toIso8601String(),
      };

  Map<String, dynamic> toMap() => toJson();

  bool matchesQuery(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return namaSensor.toLowerCase().contains(q) ||
        jenisSensor.toLowerCase().contains(q) ||
        lokasiLahan.toLowerCase().contains(q);
  }

  static int? _asInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }

  static DateTime? _asDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}
