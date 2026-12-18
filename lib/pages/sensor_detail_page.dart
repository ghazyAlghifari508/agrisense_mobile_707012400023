import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/auth_cubit.dart';
import '../cubits/connectivity_cubit.dart';
import '../cubits/sensor_cubit.dart';
import '../models/sensor.dart';
import '../utils/date_formatter.dart';
import '../widgets/app_feedback.dart';
import 'sensor_form_page.dart';

/// Halaman detail sensor lengkap. Aksi Ubah & Hapus hanya tampil untuk Admin.
class SensorDetailPage extends StatefulWidget {
  const SensorDetailPage({super.key, required this.initialSensor});

  final Sensor initialSensor;

  @override
  State<SensorDetailPage> createState() => _SensorDetailPageState();
}

class _SensorDetailPageState extends State<SensorDetailPage> {
  late Sensor _sensor;
  bool _loadingDetail = false;

  @override
  void initState() {
    super.initState();
    _sensor = widget.initialSensor;
    _fetchDetail();
  }

  Future<void> _fetchDetail() async {
    setState(() => _loadingDetail = true);
    final updated = await context.read<SensorCubit>().loadSensorDetail(_sensor.id);
    if (!mounted) return;
    setState(() {
      if (updated != null) _sensor = updated;
      _loadingDetail = false;
    });
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Sensor'),
        content: Text('Yakin ingin menghapus sensor "${_sensor.namaSensor}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const ValueKey('confirm_delete_sensor_btn'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final isOnline = context.read<ConnectivityCubit>().state;
    final res = await context.read<SensorCubit>().deleteSensor(
          _sensor.id,
          isOnline: isOnline,
        );
    if (!mounted) return;

    showAppSnackBar(context, res.message, isError: !res.ok);
    if (res.ok) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthCubit>().state.isAdmin;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Sensor'),
        actions: isAdmin
            ? [
                IconButton(
                  key: const ValueKey('edit_sensor_btn'),
                  tooltip: 'Ubah Sensor',
                  onPressed: () async {
                    final edited = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                        builder: (_) => SensorFormPage(sensor: _sensor),
                      ),
                    );
                    if (edited == true && mounted) {
                      await _fetchDetail();
                    }
                  },
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  key: const ValueKey('delete_sensor_btn'),
                  tooltip: 'Hapus Sensor',
                  onPressed: _confirmDelete,
                  icon: const Icon(Icons.delete_outline),
                ),
              ]
            : null,
      ),
      body: RefreshIndicator(
        onRefresh: _fetchDetail,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_loadingDetail) const LinearProgressIndicator(),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: scheme.primary.withValues(alpha: 0.14),
                          child: Icon(Icons.sensors, color: scheme.primary, size: 28),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            _sensor.namaSensor,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    _DetailItem(label: 'Jenis Sensor', value: _sensor.jenisSensor),
                    _DetailItem(label: 'Lokasi Lahan', value: _sensor.lokasiLahan),
                    _DetailItem(
                      label: 'Ambang Batas',
                      value: _sensor.ambangBatas?.toString() ?? '-',
                    ),
                    _DetailItem(
                      label: 'Deskripsi',
                      value: (_sensor.deskripsi == null || _sensor.deskripsi!.isEmpty)
                          ? '-'
                          : _sensor.deskripsi!,
                    ),
                    _DetailItem(
                      label: 'Terdaftar Pada',
                      value: formatDateTime(_sensor.createdAt),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailItem extends StatelessWidget {
  const _DetailItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
