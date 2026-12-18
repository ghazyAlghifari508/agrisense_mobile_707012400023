import 'package:flutter/material.dart';

import '../config/app_theme.dart';

/// Kunci global ScaffoldMessenger agar notifikasi tetap tampil saat transisi halaman (misal 401 -> Login).
final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

/// Menampilkan SnackBar hijau (sukses) atau merah (galat) secara seragam.
void showAppSnackBar(
  BuildContext? context,
  String message, {
  bool isError = false,
}) {
  final messenger = rootScaffoldMessengerKey.currentState ??
      (context != null ? ScaffoldMessenger.maybeOf(context) : null);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
        ),
        backgroundColor: isError ? AppTheme.errorRed : AppTheme.successGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 3),
      ),
    );
}
