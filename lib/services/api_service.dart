import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/laporan.dart';
import '../models/sensor.dart';
import '../models/session.dart';
import '../models/user.dart';
import 'file_picker_service.dart';
import 'local_db.dart';

/// Pengecualian standar untuk komunikasi REST API AgriSense.
class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.statusCode = 0,
    this.errors = const {},
    this.isNetwork = false,
  });

  final String message;
  final int statusCode;
  final Map<String, List<String>> errors;
  final bool isNetwork;

  @override
  String toString() => message;
}

/// Pembungkus hasil respons API beserta pesan untuk ditampilkan pada SnackBar.
class ApiResult<T> {
  const ApiResult(this.data, this.message);

  final T data;
  final String message;
}

/// Seluruh permintaan HTTP AgriSense dikumpulkan di dalam ApiService.
class ApiService {
  ApiService(
    this._db, {
    String? baseUrl,
    http.Client? client,
    Duration? timeout,
  })  : baseUrl = baseUrl ?? ApiConfig.baseUrl,
        _client = client ?? http.Client(),
        _timeout = timeout ?? ApiConfig.timeout;

  final LocalDb _db;
  final String baseUrl;
  final http.Client _client;
  final Duration _timeout;

  /// Callback ketika server merespons `401` pada permintaan terautentikasi.
  void Function()? onUnauthorized;

  // ==================== AUTENTIKASI ====================

  Future<ApiResult<Session>> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final body = await _requestJson(
      'POST',
      '/register',
      auth: false,
      body: {
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );
    return ApiResult(
      _parseSession(body),
      body['message']?.toString() ?? 'Registrasi akun petani berhasil.',
    );
  }

  Future<ApiResult<Session>> login({
    required String email,
    required String password,
  }) async {
    final body = await _requestJson(
      'POST',
      '/login',
      auth: false,
      body: {'email': email, 'password': password},
    );
    return ApiResult(
      _parseSession(body),
      body['message']?.toString() ?? 'Login berhasil.',
    );
  }

  Future<void> logout() async {
    await _requestJson('POST', '/logout', auth: true);
  }

  Future<User> me() async {
    final body = await _requestJson('GET', '/me', auth: true);
    final raw = body['data'] ?? body['user'] ?? body;
    return User.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  Session _parseSession(Map<String, dynamic> body) {
    final userRaw = body['user'] ?? (body['data'] is Map ? (body['data'] as Map)['user'] : null);
    final tokenRaw = body['token'] ?? (body['data'] is Map ? (body['data'] as Map)['token'] : null);
    return Session(
      token: tokenRaw?.toString() ?? '',
      user: User.fromJson(Map<String, dynamic>.from((userRaw ?? {}) as Map)),
      loginAt: DateTime.now().toIso8601String(),
    );
  }

  // ==================== SENSOR ====================

  Future<List<Sensor>> getSensors({String? search}) async {
    final query = (search != null && search.trim().isNotEmpty)
        ? {'search': search.trim()}
        : null;
    final body = await _requestJson('GET', '/sensor', query: query, auth: false);
    final list = body['data'];
    if (list is! List) return [];
    return list
        .map((item) => Sensor.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<Sensor> getSensor(int id) async {
    final body = await _requestJson('GET', '/sensor/$id', auth: false);
    final raw = body['data'] ?? body;
    return Sensor.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  Future<ApiResult<Sensor>> createSensor({
    required String namaSensor,
    required String jenisSensor,
    required String lokasiLahan,
    String? deskripsi,
    int? ambangBatas,
  }) async {
    final body = await _requestJson(
      'POST',
      '/sensor',
      auth: true,
      body: {
        'nama_sensor': namaSensor,
        'jenis_sensor': jenisSensor,
        'lokasi_lahan': lokasiLahan,
        'deskripsi': (deskripsi == null || deskripsi.trim().isEmpty) ? null : deskripsi.trim(),
        'ambang_batas': ambangBatas,
      },
    );
    final raw = body['data'] ?? body;
    return ApiResult(
      Sensor.fromJson(Map<String, dynamic>.from(raw as Map)),
      body['message']?.toString() ?? 'Data sensor berhasil ditambahkan.',
    );
  }

  Future<ApiResult<Sensor>> updateSensor({
    required int id,
    required String namaSensor,
    required String jenisSensor,
    required String lokasiLahan,
    String? deskripsi,
    int? ambangBatas,
  }) async {
    final body = await _requestJson(
      'PATCH',
      '/sensor/$id',
      auth: true,
      body: {
        'nama_sensor': namaSensor,
        'jenis_sensor': jenisSensor,
        'lokasi_lahan': lokasiLahan,
        'deskripsi': (deskripsi == null || deskripsi.trim().isEmpty) ? null : deskripsi.trim(),
        'ambang_batas': ambangBatas,
      },
    );
    final raw = body['data'] ?? body;
    return ApiResult(
      Sensor.fromJson(Map<String, dynamic>.from(raw as Map)),
      body['message']?.toString() ?? 'Data sensor berhasil diperbarui.',
    );
  }

  Future<String> deleteSensor(int id) async {
    final body = await _requestJson('DELETE', '/sensor/$id', auth: true);
    return body['message']?.toString() ?? 'Data sensor berhasil dihapus.';
  }

  // ==================== LAPORAN ====================

  Future<List<Laporan>> getLaporans() async {
    final body = await _requestJson('GET', '/laporan', auth: true);
    final list = body['data'];
    if (list is! List) return [];
    return list
        .map((item) => Laporan.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<ApiResult<Laporan>> createLaporan({
    required int sensorId,
    required String deskripsiLaporan,
    PickedEvidenceFile? file,
  }) async {
    final body = await _requestMultipart(
      '/laporan',
      fields: {
        'sensor_id': sensorId.toString(),
        'deskripsi_laporan': deskripsiLaporan,
      },
      file: file,
    );
    final raw = body['data'] ?? body;
    return ApiResult(
      Laporan.fromJson(Map<String, dynamic>.from(raw as Map)),
      body['message']?.toString() ?? 'Laporan berhasil dikirim.',
    );
  }

  Future<ApiResult<Laporan>> updateLaporan({
    required int id,
    required int sensorId,
    required String deskripsiLaporan,
    PickedEvidenceFile? file,
  }) async {
    final body = await _requestMultipart(
      '/laporan/$id',
      fields: {
        '_method': 'PATCH',
        'sensor_id': sensorId.toString(),
        'deskripsi_laporan': deskripsiLaporan,
      },
      file: file,
    );
    final raw = body['data'] ?? body;
    return ApiResult(
      Laporan.fromJson(Map<String, dynamic>.from(raw as Map)),
      body['message']?.toString() ?? 'Laporan berhasil diperbarui.',
    );
  }

  Future<String> deleteLaporan(int id) async {
    final body = await _requestJson('DELETE', '/laporan/$id', auth: true);
    return body['message']?.toString() ?? 'Laporan berhasil dihapus.';
  }

  // ==================== INTERNAL HTTP ====================

  Uri _buildUri(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('$baseUrl$path');
    return (query == null || query.isEmpty) ? uri : uri.replace(queryParameters: query);
  }

  Future<Map<String, String>> _buildHeaders({
    required bool auth,
    bool hasJsonBody = false,
  }) async {
    final session = auth ? await _db.getSession() : null;
    final token = session?.token;
    return {
      'Accept': 'application/json',
      if (hasJsonBody) 'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<Map<String, dynamic>> _requestJson(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    bool auth = true,
  }) async {
    final uri = _buildUri(path, query);
    final headers = await _buildHeaders(auth: auth, hasJsonBody: body != null);
    final encoded = body == null ? null : jsonEncode(body);

    return _execute(auth, () {
      switch (method) {
        case 'POST':
          return _client.post(uri, headers: headers, body: encoded);
        case 'PATCH':
          return _client.patch(uri, headers: headers, body: encoded);
        case 'DELETE':
          return _client.delete(uri, headers: headers);
        default:
          return _client.get(uri, headers: headers);
      }
    });
  }

  Future<Map<String, dynamic>> _requestMultipart(
    String path, {
    required Map<String, String> fields,
    PickedEvidenceFile? file,
  }) async {
    final headers = await _buildHeaders(auth: true);
    List<int>? fileBytes = file?.bytes;
    if (fileBytes == null && file?.path != null) {
      final f = File(file!.path!);
      if (await f.exists()) {
        fileBytes = await f.readAsBytes();
      }
    }

    return _execute(true, () async {
      final request = http.MultipartRequest('POST', _buildUri(path))
        ..headers.addAll(headers)
        ..fields.addAll(fields);
      if (file != null && fileBytes != null) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'file_bukti',
            fileBytes,
            filename: file.name,
          ),
        );
      }
      final streamed = await _client.send(request);
      return http.Response.fromStream(streamed);
    });
  }

  Future<Map<String, dynamic>> _execute(
    bool auth,
    Future<http.Response> Function() caller,
  ) async {
    http.Response response;
    try {
      response = await caller().timeout(_timeout);
    } on TimeoutException {
      throw ApiException(
        'Gagal terhubung ke server: batas waktu ${_timeout.inSeconds} detik terlampaui.',
        statusCode: 0,
        isNetwork: true,
      );
    } catch (_) {
      throw const ApiException(
        'Gagal terhubung ke server. Periksa koneksi Wi-Fi atau alamat server.',
        statusCode: 0,
        isNetwork: true,
      );
    }

    Map<String, dynamic> decodedBody = {};
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map) {
        decodedBody = Map<String, dynamic>.from(decoded);
      }
    } catch (_) {}

    final code = response.statusCode;
    if (code >= 200 && code < 300) {
      return decodedBody;
    }

    if (code == 401 && auth) {
      onUnauthorized?.call();
    }
    throw _mapFailure(code, decodedBody);
  }

  ApiException _mapFailure(int code, Map<String, dynamic> body) {
    final errors = <String, List<String>>{};
    final rawErrors = body['errors'];
    if (rawErrors is Map) {
      rawErrors.forEach((key, value) {
        errors[key.toString()] = value is List
            ? value.map((e) => e.toString()).toList()
            : [value.toString()];
      });
    }

    String? message = body['message']?.toString();
    if (code == 422 && errors.isNotEmpty) {
      message = errors.values.expand((e) => e).join('\n');
    }

    message ??= switch (code) {
      401 => 'Login gagal atau sesi telah habis.',
      403 => 'Anda tidak berhak melakukan aksi ini.',
      404 => 'Data tidak ditemukan.',
      409 => 'Email sudah terdaftar.',
      422 => 'Validasi data gagal. Periksa kembali isian Anda.',
      >= 500 => 'Terjadi kesalahan pada server.',
      _ => 'Permintaan gagal dengan kode status $code.',
    };

    return ApiException(
      message,
      statusCode: code,
      errors: errors,
      isNetwork: false,
    );
  }
}
