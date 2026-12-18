import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/auth_cubit.dart';
import '../cubits/laporan_cubit.dart';
import '../cubits/sensor_cubit.dart';
import '../widgets/laporan_card.dart';
import '../widgets/server_error_view.dart';

/// Halaman Dashboard berbeda antara Admin (statistik sensor & laporan) dan Petani (daftar laporan miliknya).
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  Future<void> _refresh(BuildContext context) async {
    await Future.wait([
      context.read<SensorCubit>().loadSensors(),
      context.read<LaporanCubit>().loadLaporans(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthCubit>().state;
    final sensorState = context.watch<SensorCubit>().state;
    final laporanState = context.watch<LaporanCubit>().state;
    final isAdmin = auth.isAdmin;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (sensorState.hasServerError && laporanState.hasServerError) {
      return ServerErrorView(
        message: sensorState.errorMessage ?? 'Tidak dapat menjangkau server AgriSense.',
        onRetry: () => _refresh(context),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _refresh(context),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                colors: [
                  scheme.primary,
                  scheme.primary.withValues(alpha: 0.78),
                ],
              ),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: scheme.onPrimary.withValues(alpha: 0.2),
                  child: Icon(
                    Icons.agriculture_outlined,
                    color: scheme.onPrimary,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Halo, ${auth.user?.name ?? 'Pengguna'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: scheme.onPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isAdmin ? 'Administrator' : 'Petani',
                        style: TextStyle(
                          color: scheme.onPrimary.withValues(alpha: 0.9),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (isAdmin) ...[
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    icon: Icons.sensors_outlined,
                    iconColor: const Color(0xFF558B2F),
                    count: sensorState.items.length,
                    label: 'Sensor',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    icon: Icons.report_outlined,
                    iconColor: const Color(0xFFEF6C00),
                    count: laporanState.items.length,
                    label: 'Laporan',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Laporan Terbaru',
              style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            if (laporanState.isLoading && laporanState.items.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (laporanState.items.isEmpty)
              const EmptyStateView(
                icon: Icons.report_outlined,
                message: 'Belum ada laporan kondisi sensor dari petani.',
              )
            else
              for (final item in laporanState.items.take(5))
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: LaporanCard(laporan: item, showReporter: true),
                ),
          ] else ...[
            Text(
              'Laporan Saya',
              style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            if (laporanState.isLoading && laporanState.items.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (laporanState.items.isEmpty)
              const EmptyStateView(
                icon: Icons.report_outlined,
                message:
                    'Anda belum mengirim laporan.\nBuka menu Laporan untuk mengirim kondisi sensor.',
              )
            else
              for (final item in laporanState.items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: LaporanCard(laporan: item),
                ),
          ],
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.count,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final int count;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: iconColor.withValues(alpha: 0.14),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(height: 12),
            Text(
              '$count',
              style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
