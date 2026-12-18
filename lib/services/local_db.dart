import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/laporan.dart';
import '../models/sensor.dart';
import '../models/session.dart';

/// Layanan penyimpanan lokal SQLite dengan berkas `agrisense.db`.
class LocalDb {
  LocalDb._(this._db);

  final Database _db;

  static LocalDb? _instance;

  /// Membuka atau mengambil instance tunggal `agrisense.db`.
  static Future<LocalDb> instance() async {
    if (_instance != null) return _instance!;
    final dbPath = p.join(await getDatabasesPath(), 'agrisense.db');
    _instance = await open(path: dbPath);
    return _instance!;
  }

  /// Membuka database pada path tertentu (mendukung pengujian unit via `sqflite_common_ffi`).
  static Future<LocalDb> open({
    required String path,
    DatabaseFactory? factory,
  }) async {
    final db = await (factory ?? databaseFactory).openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (database, version) async {
          await database.execute('''
            CREATE TABLE session (
              id INTEGER PRIMARY KEY,
              token TEXT NOT NULL,
              user_id INTEGER NOT NULL,
              name TEXT NOT NULL,
              email TEXT NOT NULL,
              role TEXT NOT NULL,
              login_at TEXT NOT NULL
            )
          ''');
          await database.execute('''
            CREATE TABLE settings (
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL
            )
          ''');
          await database.execute('''
            CREATE TABLE sensor (
              id INTEGER PRIMARY KEY,
              nama_sensor TEXT NOT NULL,
              jenis_sensor TEXT NOT NULL,
              lokasi_lahan TEXT NOT NULL,
              deskripsi TEXT,
              ambang_batas INTEGER,
              created_at TEXT,
              synced_at TEXT NOT NULL
            )
          ''');
          await database.execute('''
            CREATE TABLE laporan (
              id INTEGER PRIMARY KEY,
              user_id INTEGER NOT NULL,
              sensor_id INTEGER NOT NULL,
              deskripsi_laporan TEXT NOT NULL,
              nama_file TEXT,
              file_url TEXT,
              sensor_nama_sensor TEXT,
              sensor_lokasi_lahan TEXT,
              sensor_jenis_sensor TEXT,
              user_name TEXT,
              created_at TEXT,
              synced_at TEXT NOT NULL
            )
          ''');
        },
      ),
    );
    return LocalDb._(db);
  }

  Future<void> close() async {
    await _db.close();
    if (identical(_instance, this)) {
      _instance = null;
    }
  }

  // ==================== SESSION ====================

  Future<void> saveSession(Session session) async {
    await _db.insert(
      'session',
      session.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Session?> getSession() async {
    final rows = await _db.query('session', where: 'id = ?', whereArgs: [1], limit: 1);
    if (rows.isEmpty) return null;
    return Session.fromMap(rows.first);
  }

  /// Menghapus sesi autentikasi beserta cache laporan milik pengguna saat logout.
  Future<void> clearSession() async {
    await _db.transaction((txn) async {
      await txn.delete('session');
      await txn.delete('laporan');
    });
  }

  // ==================== SETTINGS ====================

  Future<void> saveSetting(String key, String value) async {
    await _db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> getSetting(String key) async {
    final rows = await _db.query('settings', where: 'key = ?', whereArgs: [key], limit: 1);
    if (rows.isEmpty) return null;
    return rows.first['value']?.toString();
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    await saveSetting('theme_mode', mode == ThemeMode.dark ? 'dark' : 'light');
  }

  Future<ThemeMode> getThemeMode() async {
    final value = await getSetting('theme_mode');
    return value == 'dark' ? ThemeMode.dark : ThemeMode.light;
  }

  Future<void> saveLastSync(DateTime time) async {
    await saveSetting('last_sync', time.toIso8601String());
  }

  Future<DateTime?> getLastSync() async {
    final raw = await getSetting('last_sync');
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  // ==================== SENSOR ====================

  Future<void> replaceSensors(List<Sensor> items) async {
    final now = DateTime.now().toIso8601String();
    await _db.transaction((txn) async {
      await txn.delete('sensor');
      for (final item in items) {
        final map = item.toMap();
        map['synced_at'] = now;
        await txn.insert('sensor', map, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  Future<void> saveSensor(Sensor item) async {
    final map = item.toMap();
    map['synced_at'] = DateTime.now().toIso8601String();
    await _db.insert('sensor', map, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Sensor>> getSensors({String? search}) async {
    final rows = await _db.query('sensor', orderBy: 'id DESC');
    final all = rows.map(Sensor.fromMap).toList();
    if (search == null || search.trim().isEmpty) return all;
    return all.where((s) => s.matchesQuery(search)).toList();
  }

  Future<Sensor?> getSensor(int id) async {
    final rows = await _db.query('sensor', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return Sensor.fromMap(rows.first);
  }

  Future<void> deleteSensor(int id) async {
    await _db.delete('sensor', where: 'id = ?', whereArgs: [id]);
  }

  // ==================== LAPORAN ====================

  Future<void> replaceLaporans(List<Laporan> items) async {
    final now = DateTime.now().toIso8601String();
    await _db.transaction((txn) async {
      await txn.delete('laporan');
      for (final item in items) {
        final map = item.toMap();
        map['synced_at'] = now;
        await txn.insert('laporan', map, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  Future<void> saveLaporan(Laporan item) async {
    final map = item.toMap();
    map['synced_at'] = DateTime.now().toIso8601String();
    await _db.insert('laporan', map, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Laporan>> getLaporans() async {
    final rows = await _db.query('laporan', orderBy: 'id DESC');
    return rows.map(Laporan.fromMap).toList();
  }

  Future<void> deleteLaporan(int id) async {
    await _db.delete('laporan', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearLaporans() async {
    await _db.delete('laporan');
  }
}
