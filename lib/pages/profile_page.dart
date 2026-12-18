import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../config/api_config.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/laporan_cubit.dart';
import '../cubits/theme_cubit.dart';
import '../widgets/app_feedback.dart';

/// Halaman Profil berisi informasi akun aktif, mode tema tersimpan, identitas pengembang, dan Logout.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  Future<void> _confirmLogout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar Aplikasi'),
        content: const Text(
          'Sesi login dan cache laporan di perangkat akan dihapus. Lanjutkan logout?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const ValueKey('confirm_logout_btn'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;

    await context.read<AuthCubit>().logout();
    if (!context.mounted) return;
    context.read<LaporanCubit>().clearState();
    showAppSnackBar(context, 'Anda telah keluar dari aplikasi.');
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthCubit>().state.user;
    final isDark = context.watch<ThemeCubit>().state == ThemeMode.dark;
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: scheme.primary.withValues(alpha: 0.16),
                  child: Text(
                    (user?.name.isNotEmpty == true ? user!.name[0] : 'U').toUpperCase(),
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: scheme.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.name ?? '-',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        user?.email ?? '-',
                        style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: scheme.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          user?.isAdmin == true ? 'Role: Admin' : 'Role: Petani',
                          style: TextStyle(
                            color: scheme.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                key: const ValueKey('profile_theme_switch'),
                secondary: Icon(isDark ? Icons.dark_mode : Icons.light_mode),
                title: const Text('Mode Gelap'),
                subtitle: const Text('Preferensi tema tersimpan pada SQLite'),
                value: isDark,
                onChanged: (val) => context.read<ThemeCubit>().setDarkMode(val),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.dns_outlined),
                title: const Text('Alamat Server API'),
                subtitle: Text(ApiConfig.baseUrl),
              ),
              const Divider(height: 1),
              const ListTile(
                leading: Icon(Icons.storage_outlined),
                title: Text('Penyimpanan Lokal'),
                subtitle: Text('SQLite (agrisense.db) & State Management Cubit'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Identitas Pengembang Praktikum PPBL',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                ),
                SizedBox(height: 8),
                Text('Nama   : Ghazy Nabil Alghfari'),
                Text('NIM    : 707012400023'),
                Text('Kelas  : D4SIKC (48-03)'),
                Text('Prodi  : D4 Sistem Informasi Kota Cerdas'),
                Text('Kampus : Universitas Telkom'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        OutlinedButton.icon(
          key: const ValueKey('logout_button'),
          onPressed: () => _confirmLogout(context),
          icon: Icon(Icons.logout, color: scheme.error),
          label: Text(
            'Keluar (Logout)',
            style: TextStyle(color: scheme.error, fontWeight: FontWeight.w700),
          ),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            side: BorderSide(color: scheme.error),
          ),
        ),
      ],
    );
  }
}
