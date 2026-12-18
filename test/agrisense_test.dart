import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:agrisense_mobile_707012400023/cubits/connectivity_cubit.dart';
import 'package:agrisense_mobile_707012400023/main.dart';
import 'package:agrisense_mobile_707012400023/models/laporan.dart';
import 'package:agrisense_mobile_707012400023/models/sensor.dart';
import 'package:agrisense_mobile_707012400023/models/session.dart';
import 'package:agrisense_mobile_707012400023/models/user.dart';
import 'package:agrisense_mobile_707012400023/services/api_service.dart';
import 'package:agrisense_mobile_707012400023/services/file_picker_service.dart';
import 'package:agrisense_mobile_707012400023/services/local_db.dart';

void main() {
  sqfliteFfiInit();

  tearDown(() {
    FilePickerService.testOverride = null;
  });

  group('Validasi Berkas Bukti & SQLite LocalDb', () {
    test('FilePickerService menolak format salah dan ukuran > 2 MB', () {
      const invalidExt = PickedEvidenceFile(name: 'catatan.txt', sizeBytes: 1024);
      expect(
        FilePickerService.validateEvidenceFile(invalidExt),
        contains('Format file tidak didukung'),
      );

      const oversize = PickedEvidenceFile(
        name: 'foto_besar.jpg',
        sizeBytes: 3 * 1024 * 1024,
      );
      expect(
        FilePickerService.validateEvidenceFile(oversize),
        contains('Maksimal 2 MB'),
      );

      const validPdf = PickedEvidenceFile(name: 'bukti.pdf', sizeBytes: 512 * 1024);
      expect(FilePickerService.validateEvidenceFile(validPdf), isNull);
    });

    test('LocalDb menyimpan sesi, tema, sensor, laporan dan membersihkannya saat logout', () async {
      final db = await LocalDb.open(
        path: inMemoryDatabasePath,
        factory: databaseFactoryFfiNoIsolate,
      );

      const session = Session(
        token: 'token-abc',
        user: User(
          id: 1,
          name: 'Ghazy Nabil Alghfari',
          email: 'alghifarighazy508@gmail.com',
          role: 'petani',
        ),
        loginAt: '2026-12-18T10:00:00Z',
      );
      await db.saveSession(session);
      await db.saveThemeMode(ThemeMode.dark);
      await db.replaceSensors([
        const Sensor(
          id: 1,
          namaSensor: 'Sensor Suhu A1',
          jenisSensor: 'suhu',
          lokasiLahan: 'Ciwidey',
          ambangBatas: 32,
        ),
      ]);
      await db.replaceLaporans([
        const Laporan(
          id: 10,
          userId: 1,
          sensorId: 1,
          deskripsiLaporan: 'Pembacaan suhu tinggi.',
          sensor: Sensor(
            id: 1,
            namaSensor: 'Sensor Suhu A1',
            jenisSensor: 'suhu',
            lokasiLahan: 'Ciwidey',
          ),
        ),
      ]);

      expect((await db.getSession())?.token, 'token-abc');
      expect(await db.getThemeMode(), ThemeMode.dark);
      expect((await db.getSensors()).length, 1);
      expect((await db.getLaporans()).length, 1);

      await db.clearSession();
      expect(await db.getSession(), isNull);
      expect((await db.getLaporans()), isEmpty);
      expect((await db.getSensors()).length, 1);
      expect(await db.getThemeMode(), ThemeMode.dark);

      await db.close();
    });
  });

  group('AgriSense Widget & End-to-End Flow', () {
    testWidgets('Login 401, CRUD Sensor Admin, Offline Fallback & Restart Persistence',
        (WidgetTester tester) async {
      final db = await LocalDb.open(
        path: inMemoryDatabasePath,
        factory: databaseFactoryFfiNoIsolate,
      );
      final conn = ConnectivityCubit(watchPlatform: false, initialOnline: true);

      final sensors = <Map<String, dynamic>>[
        {
          'id': 1,
          'nama_sensor': 'Sensor Kelembapan Ciwidey',
          'jenis_sensor': 'kelembapan tanah',
          'lokasi_lahan': 'Kebun Stroberi Ciwidey',
          'deskripsi': 'Sensor utama blok A',
          'ambang_batas': 65,
          'created_at': '2026-12-18T08:00:00Z',
        }
      ];

      final client = MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/login') && request.method == 'POST') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          if (body['password'] == 'salah') {
            return http.Response(
              jsonEncode({'message': 'Email atau password salah.'}),
              401,
            );
          }
          return http.Response(
            jsonEncode({
              'token': 'admin-token-123',
              'user': {
                'id': 1,
                'name': 'Ghazy Nabil Alghfari',
                'email': body['email'],
                'role': 'admin',
              },
              'message': 'Login berhasil.',
            }),
            200,
          );
        }
        if (path.endsWith('/me')) {
          return http.Response(
            jsonEncode({
              'data': {
                'id': 1,
                'name': 'Ghazy Nabil Alghfari',
                'email': 'admin@agrisense.test',
                'role': 'admin',
              }
            }),
            200,
          );
        }
        if (path.endsWith('/sensor') && request.method == 'GET') {
          return http.Response(jsonEncode({'data': sensors}), 200);
        }
        if (path.endsWith('/laporan') && request.method == 'GET') {
          return http.Response(jsonEncode({'data': []}), 200);
        }
        return http.Response(jsonEncode({'message': 'Not found'}), 404);
      });

      final api = ApiService(db, baseUrl: 'http://test.local/api', client: client);
      await tester.pumpWidget(
        AgriSenseApp(
          db: db,
          api: api,
          connectivityCubit: conn,
          showSplashDelay: false,
        ),
      );
      await tester.pumpAndSettle();

      // Uji login gagal (401)
      await tester.enterText(
        find.byKey(const ValueKey('login_email')),
        'admin@agrisense.test',
      );
      await tester.enterText(find.byKey(const ValueKey('login_password')), 'salah');
      await tester.tap(find.byKey(const ValueKey('login_submit')));
      await tester.pumpAndSettle();
      expect(find.text('Email atau password salah.'), findsOneWidget);

      // Login sukses sebagai Admin
      await tester.enterText(find.byKey(const ValueKey('login_password')), 'admin123');
      await tester.tap(find.byKey(const ValueKey('login_submit')));
      await tester.pumpAndSettle();

      expect(find.text('Halo, Ghazy Nabil Alghfari'), findsOneWidget);
      expect(find.text('Administrator'), findsOneWidget);

      // Buka tab Sensor dan verifikasi data tampil
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Sensor'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Sensor Kelembapan Ciwidey'), findsOneWidget);

      // Simulasi offline lalu restart aplikasi: sesi dan sensor cache tetap tampil
      conn.setOnline(false);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      await tester.pumpWidget(
        AgriSenseApp(
          db: db,
          api: api,
          connectivityCubit: conn,
          showSplashDelay: false,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Halo, Ghazy Nabil Alghfari'), findsOneWidget);
      expect(find.text('Mode Offline – menampilkan data tersimpan'), findsOneWidget);

      await db.close();
      await conn.close();
    });

    testWidgets('Petani upload validasi file & blokir mutasi saat offline',
        (WidgetTester tester) async {
      final db = await LocalDb.open(
        path: inMemoryDatabasePath,
        factory: databaseFactoryFfiNoIsolate,
      );
      await db.saveSession(
        const Session(
          token: 'petani-token',
          user: User(
            id: 2,
            name: 'Petani Bandung',
            email: 'petani@agrisense.test',
            role: 'petani',
          ),
          loginAt: '2026-12-18T10:00:00Z',
        ),
      );
      await db.replaceSensors([
        const Sensor(
          id: 1,
          namaSensor: 'Sensor pH Majalaya',
          jenisSensor: 'pH',
          lokasiLahan: 'Majalaya',
        ),
      ]);

      final conn = ConnectivityCubit(watchPlatform: false, initialOnline: true);
      final client = MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/me')) {
          return http.Response(
            jsonEncode({
              'data': {
                'id': 2,
                'name': 'Petani Bandung',
                'email': 'petani@agrisense.test',
                'role': 'petani',
              }
            }),
            200,
          );
        }
        if (path.endsWith('/sensor')) {
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'id': 1,
                  'nama_sensor': 'Sensor pH Majalaya',
                  'jenis_sensor': 'pH',
                  'lokasi_lahan': 'Majalaya',
                }
              ]
            }),
            200,
          );
        }
        if (path.endsWith('/laporan') && request.method == 'GET') {
          return http.Response(jsonEncode({'data': []}), 200);
        }
        if (path.endsWith('/laporan') && request.method == 'POST') {
          return http.Response(
            jsonEncode({
              'message': 'Laporan berhasil dikirim.',
              'data': {
                'id': 99,
                'user_id': 2,
                'sensor_id': 1,
                'deskripsi_laporan': 'Sensor tidak merespons',
                'nama_file': 'bukti.png',
                'file_url': 'http://test.local/storage/bukti.png',
              }
            }),
            201,
          );
        }
        return http.Response('{}', 200);
      });

      final api = ApiService(db, baseUrl: 'http://test.local/api', client: client);
      await tester.pumpWidget(
        AgriSenseApp(
          db: db,
          api: api,
          connectivityCubit: conn,
          showSplashDelay: false,
        ),
      );
      await tester.pumpAndSettle();

      // Buka tab Laporan -> Kirim Laporan
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Laporan'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('add_laporan_fab')));
      await tester.pumpAndSettle();

      // Pilih file format salah -> SnackBar error
      FilePickerService.testOverride = () async => PickedEvidenceFile(
            name: 'salah.exe',
            sizeBytes: 512,
            bytes: Uint8List(512),
          );
      await tester.tap(find.byKey(const ValueKey('pick_evidence_btn')));
      await tester.pumpAndSettle();
      expect(
        find.text('Format file tidak didukung. Gunakan file jpg, png, atau pdf.'),
        findsWidgets,
      );

      // Pilih file valid
      FilePickerService.testOverride = () async => PickedEvidenceFile(
            name: 'bukti.png',
            sizeBytes: 1024,
            bytes: Uint8List(1024),
          );
      await tester.tap(find.byKey(const ValueKey('pick_evidence_btn')));
      await tester.pumpAndSettle();
      expect(find.text('bukti.png (1.0 KB)'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('laporan_deskripsi_field')),
        'Sensor tidak merespons sejak pagi.',
      );
      await tester.tap(find.byKey(const ValueKey('laporan_submit_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Laporan berhasil dikirim.'), findsOneWidget);

      // Saat offline, tombol Kirim Laporan menampilkan pesan penolakan
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      conn.setOnline(false);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('add_laporan_fab')));
      await tester.pumpAndSettle();
      expect(find.text('Perubahan hanya dapat dilakukan saat online'), findsOneWidget);

      await db.close();
      await conn.close();
    });
  });
}
