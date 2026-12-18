import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Memantau status jaringan perangkat (online/offline) secara real-time.
class ConnectivityCubit extends Cubit<bool> {
  ConnectivityCubit({bool watchPlatform = true, bool initialOnline = true})
      : super(initialOnline) {
    if (watchPlatform) {
      _init();
    }
  }

  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  Future<void> _init() async {
    try {
      final results = await _connectivity.checkConnectivity();
      emit(_hasConnection(results));
    } catch (_) {}

    _subscription = _connectivity.onConnectivityChanged.listen((results) {
      final connected = _hasConnection(results);
      if (connected != state) {
        emit(connected);
      }
    });
  }

  bool _hasConnection(List<ConnectivityResult> results) {
    if (results.isEmpty) return false;
    return results.any((r) => r != ConnectivityResult.none);
  }

  /// Setter manual untuk simulasi pergantian jaringan pada pengujian otomatis.
  void setOnline(bool online) {
    if (online != state) {
      emit(online);
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
