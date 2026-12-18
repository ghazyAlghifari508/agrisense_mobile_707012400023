import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/session.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../services/local_db.dart';

enum AuthStatus { checking, authenticated, unauthenticated }

class AuthState {
  const AuthState({
    required this.status,
    this.session,
    this.isSubmitting = false,
    this.feedbackMessage,
    this.isError = false,
  });

  factory AuthState.checking() => const AuthState(status: AuthStatus.checking);

  final AuthStatus status;
  final Session? session;
  final bool isSubmitting;
  final String? feedbackMessage;
  final bool isError;

  User? get user => session?.user;
  bool get isAdmin => session?.user.isAdmin ?? false;
  bool get isAuthenticated => status == AuthStatus.authenticated && session != null;

  AuthState copyWith({
    AuthStatus? status,
    Session? session,
    bool clearSession = false,
    bool? isSubmitting,
    String? feedbackMessage,
    bool clearFeedback = false,
    bool? isError,
  }) {
    return AuthState(
      status: status ?? this.status,
      session: clearSession ? null : (session ?? this.session),
      isSubmitting: isSubmitting ?? this.isSubmitting,
      feedbackMessage: clearFeedback ? null : (feedbackMessage ?? this.feedbackMessage),
      isError: isError ?? this.isError,
    );
  }
}

/// Mengelola registrasi, login, logout, dan pengecekan sesi persisten di SQLite.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._api, this._db) : super(AuthState.checking()) {
    _api.onUnauthorized = handleUnauthorized;
  }

  final ApiService _api;
  final LocalDb _db;

  /// Mengecek sesi tersimpan di SQLite saat Splash Screen dibuka.
  /// Jika token ada, user langsung masuk ke Dashboard meski saat offline/restart.
  Future<void> checkSession({bool showSplashDelay = true}) async {
    emit(state.copyWith(status: AuthStatus.checking, clearFeedback: true));
    if (showSplashDelay) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }

    final saved = await _db.getSession();
    if (saved == null || saved.token.isEmpty) {
      emit(state.copyWith(status: AuthStatus.unauthenticated, clearSession: true));
      return;
    }

    // Masuk langsung menggunakan sesi lokal agar tetap bisa digunakan saat offline.
    emit(state.copyWith(status: AuthStatus.authenticated, session: saved));

    // Verifikasi token di latar belakang jika server terjangkau.
    try {
      final freshUser = await _api.me();
      final updated = Session(
        token: saved.token,
        user: freshUser,
        loginAt: saved.loginAt,
      );
      await _db.saveSession(updated);
      emit(state.copyWith(status: AuthStatus.authenticated, session: updated));
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _db.clearSession();
        emit(state.copyWith(
          status: AuthStatus.unauthenticated,
          clearSession: true,
          feedbackMessage: 'Sesi login telah habis. Silakan masuk kembali.',
          isError: true,
        ));
      }
    }
  }

  Future<bool> login(String email, String password) async {
    emit(state.copyWith(isSubmitting: true, clearFeedback: true));
    try {
      final result = await _api.login(email: email.trim(), password: password);
      await _db.saveSession(result.data);
      emit(state.copyWith(
        status: AuthStatus.authenticated,
        session: result.data,
        isSubmitting: false,
        feedbackMessage: result.message,
        isError: false,
      ));
      return true;
    } on ApiException catch (e) {
      emit(state.copyWith(
        isSubmitting: false,
        feedbackMessage: e.message,
        isError: true,
      ));
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    emit(state.copyWith(isSubmitting: true, clearFeedback: true));
    try {
      final result = await _api.register(
        name: name.trim(),
        email: email.trim(),
        password: password,
        passwordConfirmation: passwordConfirmation,
      );
      await _db.saveSession(result.data);
      emit(state.copyWith(
        status: AuthStatus.authenticated,
        session: result.data,
        isSubmitting: false,
        feedbackMessage: result.message,
        isError: false,
      ));
      return true;
    } on ApiException catch (e) {
      emit(state.copyWith(
        isSubmitting: false,
        feedbackMessage: e.message,
        isError: true,
      ));
      return false;
    }
  }

  Future<void> logout() async {
    emit(state.copyWith(isSubmitting: true, clearFeedback: true));
    try {
      await _api.logout();
    } catch (_) {
      // Sesi lokal tetap wajib dibersihkan meski server tidak terjangkau saat logout.
    }
    await _db.clearSession();
    emit(state.copyWith(
      status: AuthStatus.unauthenticated,
      clearSession: true,
      isSubmitting: false,
      feedbackMessage: 'Anda telah keluar dari aplikasi.',
      isError: false,
    ));
  }

  /// Otomatis logout apabila token ditolak server dengan kode 401.
  Future<void> handleUnauthorized() async {
    if (state.status != AuthStatus.authenticated) return;
    await _db.clearSession();
    emit(state.copyWith(
      status: AuthStatus.unauthenticated,
      clearSession: true,
      isSubmitting: false,
      feedbackMessage: 'Sesi telah berakhir (401). Silakan login kembali.',
      isError: true,
    ));
  }
}
