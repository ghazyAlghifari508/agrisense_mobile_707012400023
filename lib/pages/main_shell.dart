import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/auth_cubit.dart';
import '../cubits/connectivity_cubit.dart';
import '../cubits/laporan_cubit.dart';
import '../cubits/sensor_cubit.dart';
import '../cubits/theme_cubit.dart';
import '../widgets/app_feedback.dart';
import '../widgets/connectivity_banner.dart';
import 'dashboard_page.dart';
import 'laporan_list_page.dart';
import 'profile_page.dart';
import 'sensor_list_page.dart';

/// Kerangka navigasi utama dengan AppBar seragam, banner koneksi, dan 4 menu role-aware.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(_syncAll);
  }

  Future<void> _syncAll() async {
    if (!mounted) return;
    await Future.wait([
      context.read<SensorCubit>().loadSensors(),
      context.read<LaporanCubit>().loadLaporans(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeCubit>().state == ThemeMode.dark;
    final isOnline = context.watch<ConnectivityCubit>().state;
    final sensorState = context.watch<SensorCubit>().state;
    final laporanState = context.watch<LaporanCubit>().state;

    final effectiveOnline = isOnline && !sensorState.isOffline && !laporanState.isOffline;
    final latestSync = _pickLatestSync(sensorState.lastSync, laporanState.lastSync);

    const pages = [
      DashboardPage(),
      SensorListPage(),
      LaporanListPage(),
      ProfilePage(),
    ];

    return BlocListener<ConnectivityCubit, bool>(
      listenWhen: (prev, curr) => prev != curr && curr == true,
      listener: (context, _) async {
        showAppSnackBar(context, 'Koneksi kembali tersambung. Menyinkronkan data...');
        await context.read<AuthCubit>().checkSession(showSplashDelay: false);
        await _syncAll();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'AgriSense – Monitoring Sensor Pertanian Kabupaten Bandung',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
          ),
          actions: [
            IconButton(
              key: const ValueKey('theme_toggle_btn'),
              tooltip: isDark ? 'Aktifkan Mode Terang' : 'Aktifkan Mode Gelap',
              onPressed: () => context.read<ThemeCubit>().toggleTheme(),
              icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
            ),
          ],
        ),
        body: Column(
          children: [
            ConnectivityBanner(
              isOnline: effectiveOnline,
              lastSync: latestSync,
            ),
            Expanded(
              child: IndexedStack(
                index: _selectedIndex,
                children: pages,
              ),
            ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'Dashboard',
            ),
            NavigationDestination(
              icon: Icon(Icons.sensors_outlined),
              selectedIcon: Icon(Icons.sensors),
              label: 'Sensor',
            ),
            NavigationDestination(
              icon: Icon(Icons.report_outlined),
              selectedIcon: Icon(Icons.report),
              label: 'Laporan',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }

  DateTime? _pickLatestSync(DateTime? a, DateTime? b) {
    if (a == null) return b;
    if (b == null) return a;
    return a.isAfter(b) ? a : b;
  }
}
