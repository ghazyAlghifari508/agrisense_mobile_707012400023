import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/sensor.dart';
import '../services/api_service.dart';
import '../services/local_db.dart';

class SensorState {
  const SensorState({
    this.items = const [],
    this.isLoading = false,
    this.isOffline = false,
    this.hasServerError = false,
    this.errorMessage,
    this.searchQuery = '',
    this.lastSync,
  });

  final List<Sensor> items;
  final bool isLoading;
  final bool isOffline;
  final bool hasServerError;
  final String? errorMessage;
  final String searchQuery;
  final DateTime? lastSync;

  SensorState copyWith({
    List<Sensor>? items,
    bool? isLoading,
    bool? isOffline,
    bool? hasServerError,
    String? errorMessage,
    bool clearError = false,
    String? searchQuery,
    DateTime? lastSync,
  }) {
    return SensorState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      isOffline: isOffline ?? this.isOffline,
      hasServerError: hasServerError ?? this.hasServerError,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      searchQuery: searchQuery ?? this.searchQuery,
      lastSync: lastSync ?? this.lastSync,
    );
  }
}

class ActionResult {
  const ActionResult(this.ok, this.message);
  final bool ok;
  final String message;
}

/// Mengelola data sensor pertanian dengan strategi offline-first SQLite.
class SensorCubit extends Cubit<SensorState> {
  SensorCubit(this._api, this._db) : super(const SensorState());

  final ApiService _api;
  final LocalDb _db;

  Future<void> loadSensors({String? search}) async {
    final query = search ?? state.searchQuery;
    final cached = await _db.getSensors(search: query);
    final lastSync = await _db.getLastSync();

    emit(state.copyWith(
      items: cached,
      isLoading: true,
      hasServerError: false,
      clearError: true,
      searchQuery: query,
      lastSync: lastSync,
    ));

    try {
      final remote = await _api.getSensors(search: query);
      if (query.trim().isEmpty) {
        await _db.replaceSensors(remote);
      } else {
        for (final sensor in remote) {
          await _db.saveSensor(sensor);
        }
      }
      final now = DateTime.now();
      await _db.saveLastSync(now);

      emit(state.copyWith(
        items: remote,
        isLoading: false,
        isOffline: false,
        hasServerError: false,
        clearError: true,
        lastSync: now,
      ));
    } on ApiException catch (e) {
      final fallback = await _db.getSensors(search: query);
      emit(state.copyWith(
        items: fallback,
        isLoading: false,
        isOffline: e.isNetwork,
        hasServerError: e.isNetwork && fallback.isEmpty,
        errorMessage: e.message,
      ));
    }
  }

  Future<Sensor?> loadSensorDetail(int id) async {
    try {
      final detail = await _api.getSensor(id);
      await _db.saveSensor(detail);
      final updated = state.items.map((e) => e.id == id ? detail : e).toList();
      emit(state.copyWith(items: updated, isOffline: false));
      return detail;
    } on ApiException catch (e) {
      if (e.isNetwork) {
        emit(state.copyWith(isOffline: true));
        return _db.getSensor(id);
      }
      if (e.statusCode == 404) {
        await _db.deleteSensor(id);
        emit(state.copyWith(items: state.items.where((s) => s.id != id).toList()));
      }
      return null;
    }
  }

  Future<ActionResult> createSensor({
    required String namaSensor,
    required String jenisSensor,
    required String lokasiLahan,
    String? deskripsi,
    int? ambangBatas,
    required bool isOnline,
  }) async {
    if (!isOnline) {
      return const ActionResult(false, 'Perubahan hanya dapat dilakukan saat online.');
    }
    try {
      final result = await _api.createSensor(
        namaSensor: namaSensor,
        jenisSensor: jenisSensor,
        lokasiLahan: lokasiLahan,
        deskripsi: deskripsi,
        ambangBatas: ambangBatas,
      );
      await _db.saveSensor(result.data);
      final now = DateTime.now();
      await _db.saveLastSync(now);
      await loadSensors(search: state.searchQuery);
      return ActionResult(true, result.message);
    } on ApiException catch (e) {
      if (e.isNetwork) {
        emit(state.copyWith(isOffline: true));
      }
      return ActionResult(false, e.message);
    }
  }

  Future<ActionResult> updateSensor({
    required int id,
    required String namaSensor,
    required String jenisSensor,
    required String lokasiLahan,
    String? deskripsi,
    int? ambangBatas,
    required bool isOnline,
  }) async {
    if (!isOnline) {
      return const ActionResult(false, 'Perubahan hanya dapat dilakukan saat online.');
    }
    try {
      final result = await _api.updateSensor(
        id: id,
        namaSensor: namaSensor,
        jenisSensor: jenisSensor,
        lokasiLahan: lokasiLahan,
        deskripsi: deskripsi,
        ambangBatas: ambangBatas,
      );
      await _db.saveSensor(result.data);
      await loadSensors(search: state.searchQuery);
      return ActionResult(true, result.message);
    } on ApiException catch (e) {
      if (e.isNetwork) {
        emit(state.copyWith(isOffline: true));
      }
      return ActionResult(false, e.message);
    }
  }

  Future<ActionResult> deleteSensor(int id, {required bool isOnline}) async {
    if (!isOnline) {
      return const ActionResult(false, 'Perubahan hanya dapat dilakukan saat online.');
    }
    try {
      final message = await _api.deleteSensor(id);
      await _db.deleteSensor(id);
      emit(state.copyWith(
        items: state.items.where((s) => s.id != id).toList(),
      ));
      return ActionResult(true, message);
    } on ApiException catch (e) {
      if (e.isNetwork) {
        emit(state.copyWith(isOffline: true));
      }
      return ActionResult(false, e.message);
    }
  }
}
