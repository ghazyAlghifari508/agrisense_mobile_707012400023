import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/local_db.dart';

/// Mengelola pilihan mode terang/gelap yang tersimpan pada SQLite tabel `settings`.
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit(this._db, {ThemeMode initialMode = ThemeMode.light}) : super(initialMode);

  final LocalDb _db;

  Future<void> loadTheme() async {
    final saved = await _db.getThemeMode();
    emit(saved);
  }

  Future<void> toggleTheme() async {
    final next = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    emit(next);
    await _db.saveThemeMode(next);
  }

  Future<void> setDarkMode(bool enabled) async {
    final next = enabled ? ThemeMode.dark : ThemeMode.light;
    emit(next);
    await _db.saveThemeMode(next);
  }
}
