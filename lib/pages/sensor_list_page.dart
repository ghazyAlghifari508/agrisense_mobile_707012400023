import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/auth_cubit.dart';
import '../cubits/sensor_cubit.dart';
import '../widgets/sensor_card.dart';
import '../widgets/server_error_view.dart';
import 'sensor_detail_page.dart';
import 'sensor_form_page.dart';

/// Halaman daftar sensor pertanian dengan pencarian, pull-to-refresh, dan offline-first SQLite.
class SensorListPage extends StatefulWidget {
  const SensorListPage({super.key});

  @override
  State<SensorListPage> createState() => _SensorListPageState();
}

class _SensorListPageState extends State<SensorListPage> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    await context.read<SensorCubit>().loadSensors(search: _searchCtrl.text);
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthCubit>().state.isAdmin;
    final state = context.watch<SensorCubit>().state;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: TextField(
              key: const ValueKey('sensor_search_field'),
              controller: _searchCtrl,
              onChanged: (val) => context.read<SensorCubit>().loadSensors(search: val),
              decoration: InputDecoration(
                hintText: 'Cari nama sensor, jenis, atau lokasi lahan',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchCtrl.clear();
                          context.read<SensorCubit>().loadSensors(search: '');
                          setState(() {});
                        },
                        icon: const Icon(Icons.clear),
                      )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: _buildBody(context, state),
          ),
        ],
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              key: const ValueKey('add_sensor_fab'),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SensorFormPage()),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Tambah Sensor'),
            )
          : null,
    );
  }

  Widget _buildBody(BuildContext context, SensorState state) {
    if (state.hasServerError && state.items.isEmpty) {
      return ServerErrorView(
        message: state.errorMessage ?? 'Tidak dapat terhubung ke server.',
        onRetry: _refresh,
      );
    }

    if (state.isLoading && state.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 60),
            EmptyStateView(
              icon: Icons.sensors_outlined,
              message: 'Data sensor belum tersedia.',
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 88),
        itemCount: state.items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, idx) {
          final sensor = state.items[idx];
          return SensorCard(
            sensor: sensor,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SensorDetailPage(initialSensor: sensor),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
