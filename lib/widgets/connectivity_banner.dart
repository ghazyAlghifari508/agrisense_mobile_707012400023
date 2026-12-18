import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../utils/date_formatter.dart';

/// Penanda status koneksi online/offline di bawah AppBar beserta waktu sinkronisasi terakhir.
class ConnectivityBanner extends StatelessWidget {
  const ConnectivityBanner({
    super.key,
    required this.isOnline,
    this.lastSync,
  });

  final bool isOnline;
  final DateTime? lastSync;

  @override
  Widget build(BuildContext context) {
    final bgColor = isOnline ? const Color(0xFF4F7B2D) : AppTheme.warningOrange;
    final statusText =
        isOnline ? 'Online' : 'Mode Offline – menampilkan data tersimpan';
    final syncText = lastSync == null ? 'Belum sinkron' : 'Sinkron: ${formatDateTime(lastSync)}';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: double.infinity,
      color: bgColor,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Row(
        children: [
          Icon(
            isOnline ? Icons.wifi_rounded : Icons.wifi_off_rounded,
            size: 16,
            color: Colors.white,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              statusText,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            syncText,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
