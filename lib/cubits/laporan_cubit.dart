import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/laporan.dart';
import '../services/api_service.dart';
import '../services/file_picker_service.dart';
import '../services/local_db.dart';
import 'sensor_cubit.dart';

class LaporanState {
  const LaporanState({
    this.items = const [],
    this.isLoading = false,
    this.isOffline = false,
    this.hasServerError = false,
    this.errorMessage,
    this.lastSync,
  });

  final List<Laporan> items;
  final bool isLoading;
  final bool isOffline;
  final bool hasServerError;
  final String? errorMessage;
  final DateTime? lastSync;

  LaporanState copyWith({
    List<Laporan>? items,
    bool? isLoading,
    bool? isOffline,
    bool? hasServerError,
    String? errorMessage,
    bool clearError = false,
    DateTime? lastSync,
  }) {
    return LaporanState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      isOffline: isOffline ?? this.isOffline,
      hasServerError: hasServerError ?? this.hasServerError,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      lastSync: lastSync ?? this.lastSync,
    );
  }
}

/// Mengelola CRUD laporan kondisi sensor dan cache SQLite offline-first.
class LaporanCubit extends Cubit<LaporanState> {
  LaporanCubit(this._api, this._db) : super(const LaporanState());

  final ApiService _api;
  final LocalDb _db;

  Future<void> loadLaporans() async {
    final cached = await _db.getLaporans();
    final lastSync = await _db.getLastSync();

    emit(state.copyWith(
      items: cached,
      isLoading: true,
      hasServerError: false,
      clearError: true,
      lastSync: lastSync,
    ));

    try {
      final remote = await _api.getLaporans();
      await _db.replaceLaporans(remote);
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
      final fallback = await _db.getLaporans();
      emit(state.copyWith(
        items: fallback,
        isLoading: false,
        isOffline: e.isNetwork,
        hasServerError: e.isNetwork && fallback.isEmpty,
        errorMessage: e.message,
      ));
    }
  }

  Future<ActionResult> createLaporan({
    required int sensorId,
    required String deskripsiLaporan,
    PickedEvidenceFile? file,
    required bool isOnline,
  }) async {
    if (!isOnline) {
      return const ActionResult(false, 'Perubahan hanya dapat dilakukan saat online');
    }
    try {
      final result = await _api.createLaporan(
        sensorId: sensorId,
        deskripsiLaporan: deskripsiLaporan,
        file: file,
      );
      await _db.saveLaporan(result.data);
      await loadLaporans();
      return ActionResult(true, result.message);
    } on ApiException catch (e) {
      if (e.isNetwork) {
        return const ActionResult(false, 'Perubahan hanya dapat dilakukan saat online');
      }
      return ActionResult(false, e.message);
    }
  }

  Future<ActionResult> updateLaporan({
    required int id,
    required int sensorId,
    required String deskripsiLaporan,
    PickedEvidenceFile? file,
    required bool isOnline,
  }) async {
    if (!isOnline) {
      return const ActionResult(false, 'Perubahan hanya dapat dilakukan saat online');
    }
    try {
      final result = await _api.updateLaporan(
        id: id,
        sensorId: sensorId,
        deskripsiLaporan: deskripsiLaporan,
        file: file,
      );
      await _db.saveLaporan(result.data);
      await loadLaporans();
      return ActionResult(true, result.message);
    } on ApiException catch (e) {
      if (e.isNetwork) {
        return const ActionResult(false, 'Perubahan hanya dapat dilakukan saat online');
      }
      return ActionResult(false, e.message);
    }
  }

  Future<ActionResult> deleteLaporan(int id, {required bool isOnline}) async {
    if (!isOnline) {
      return const ActionResult(false, 'Perubahan hanya dapat dilakukan saat online');
    }
    try {
      final message = await _api.deleteLaporan(id);
      await _db.deleteLaporan(id);
      emit(state.copyWith(
        items: state.items.where((l) => l.id != id).toList(),
      ));
      return ActionResult(true, message);
    } on ApiException catch (e) {
      if (e.isNetwork) {
        return const ActionResult(false, 'Perubahan hanya dapat dilakukan saat online');
      }
      return ActionResult(false, e.message);
    }
  }

  void clearState() {
    emit(const LaporanState());
  }
}
