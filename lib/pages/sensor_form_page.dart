import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/connectivity_cubit.dart';
import '../cubits/sensor_cubit.dart';
import '../models/sensor.dart';
import '../widgets/app_feedback.dart';

/// Form tambah / ubah data sensor khusus Administrator.
class SensorFormPage extends StatefulWidget {
  const SensorFormPage({super.key, this.sensor});

  final Sensor? sensor;

  @override
  State<SensorFormPage> createState() => _SensorFormPageState();
}

class _SensorFormPageState extends State<SensorFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _namaCtrl;
  late final TextEditingController _lokasiCtrl;
  late final TextEditingController _deskripsiCtrl;
  late final TextEditingController _ambangCtrl;
  late String _jenisSensor;
  bool _submitting = false;

  bool get _isEdit => widget.sensor != null;

  @override
  void initState() {
    super.initState();
    final s = widget.sensor;
    _namaCtrl = TextEditingController(text: s?.namaSensor ?? '');
    _lokasiCtrl = TextEditingController(text: s?.lokasiLahan ?? '');
    _deskripsiCtrl = TextEditingController(text: s?.deskripsi ?? '');
    _ambangCtrl = TextEditingController(text: s?.ambangBatas?.toString() ?? '');
    _jenisSensor = (s != null && sensorTypes.contains(s.jenisSensor))
        ? s.jenisSensor
        : sensorTypes.first;
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _lokasiCtrl.dispose();
    _deskripsiCtrl.dispose();
    _ambangCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final isOnline = context.read<ConnectivityCubit>().state;
    final ambangText = _ambangCtrl.text.trim();
    final int? ambang = ambangText.isEmpty ? null : int.tryParse(ambangText);

    setState(() => _submitting = true);
    final cubit = context.read<SensorCubit>();
    final res = _isEdit
        ? await cubit.updateSensor(
            id: widget.sensor!.id,
            namaSensor: _namaCtrl.text.trim(),
            jenisSensor: _jenisSensor,
            lokasiLahan: _lokasiCtrl.text.trim(),
            deskripsi: _deskripsiCtrl.text.trim(),
            ambangBatas: ambang,
            isOnline: isOnline,
          )
        : await cubit.createSensor(
            namaSensor: _namaCtrl.text.trim(),
            jenisSensor: _jenisSensor,
            lokasiLahan: _lokasiCtrl.text.trim(),
            deskripsi: _deskripsiCtrl.text.trim(),
            ambangBatas: ambang,
            isOnline: isOnline,
          );
    if (!mounted) return;
    setState(() => _submitting = false);

    showAppSnackBar(context, res.message, isError: !res.ok);
    if (res.ok) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Ubah Sensor' : 'Tambah Sensor')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const ValueKey('sensor_nama_field'),
                controller: _namaCtrl,
                decoration: const InputDecoration(labelText: 'Nama Sensor'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Nama sensor wajib diisi.' : null,
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                key: const ValueKey('sensor_jenis_dropdown'),
                initialValue: _jenisSensor,
                decoration: const InputDecoration(labelText: 'Jenis Sensor'),
                items: sensorTypes
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _jenisSensor = v);
                },
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Jenis sensor wajib dipilih.' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const ValueKey('sensor_lokasi_field'),
                controller: _lokasiCtrl,
                decoration: const InputDecoration(labelText: 'Lokasi Lahan'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Lokasi lahan wajib diisi.' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const ValueKey('sensor_ambang_field'),
                controller: _ambangCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Ambang Batas (opsional)',
                  hintText: 'Contoh: 80',
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return null;
                  final parsed = int.tryParse(v.trim());
                  if (parsed == null || parsed < 0) {
                    return 'Ambang batas harus berupa angka positif.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const ValueKey('sensor_deskripsi_field'),
                controller: _deskripsiCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi (opsional)',
                ),
              ),
              const SizedBox(height: 22),
              FilledButton(
                key: const ValueKey('sensor_submit_btn'),
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        _isEdit ? 'Simpan Perubahan' : 'Simpan Sensor',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
