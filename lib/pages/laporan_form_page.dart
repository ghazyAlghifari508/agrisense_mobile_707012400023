import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/connectivity_cubit.dart';
import '../cubits/laporan_cubit.dart';
import '../cubits/sensor_cubit.dart';
import '../models/laporan.dart';
import '../services/file_picker_service.dart';
import '../widgets/app_feedback.dart';

/// Form kirim dan ubah laporan kondisi sensor lengkap dengan upload & validasi file bukti.
class LaporanFormPage extends StatefulWidget {
  const LaporanFormPage({super.key, this.laporan});

  final Laporan? laporan;

  @override
  State<LaporanFormPage> createState() => _LaporanFormPageState();
}

class _LaporanFormPageState extends State<LaporanFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _deskripsiCtrl;
  int? _selectedSensorId;
  PickedEvidenceFile? _pickedFile;
  String? _fileError;
  bool _submitting = false;

  bool get _isEdit => widget.laporan != null;

  @override
  void initState() {
    super.initState();
    _deskripsiCtrl = TextEditingController(
      text: widget.laporan?.deskripsiLaporan ?? '',
    );
    _selectedSensorId = widget.laporan?.sensorId;
    final sensors = context.read<SensorCubit>().state.items;
    if (_selectedSensorId == null && sensors.isNotEmpty) {
      _selectedSensorId = sensors.first.id;
    }
  }

  @override
  void dispose() {
    _deskripsiCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final picked = await FilePickerService.pickEvidenceFile();
    if (!mounted || picked == null) return;

    final validationError = FilePickerService.validateEvidenceFile(picked);
    if (validationError != null) {
      setState(() {
        _pickedFile = null;
        _fileError = validationError;
      });
      showAppSnackBar(context, validationError, isError: true);
      return;
    }

    setState(() {
      _pickedFile = picked;
      _fileError = null;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedSensorId == null) {
      showAppSnackBar(context, 'Pilih sensor terlebih dahulu.', isError: true);
      return;
    }
    FocusScope.of(context).unfocus();

    final isOnline = context.read<ConnectivityCubit>().state;
    setState(() => _submitting = true);

    final cubit = context.read<LaporanCubit>();
    final res = _isEdit
        ? await cubit.updateLaporan(
            id: widget.laporan!.id,
            sensorId: _selectedSensorId!,
            deskripsiLaporan: _deskripsiCtrl.text.trim(),
            file: _pickedFile,
            isOnline: isOnline,
          )
        : await cubit.createLaporan(
            sensorId: _selectedSensorId!,
            deskripsiLaporan: _deskripsiCtrl.text.trim(),
            file: _pickedFile,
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
    final sensors = context.watch<SensorCubit>().state.items;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Ubah Laporan' : 'Kirim Laporan')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<int>(
                key: const ValueKey('laporan_sensor_dropdown'),
                initialValue: sensors.any((s) => s.id == _selectedSensorId)
                    ? _selectedSensorId
                    : null,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Pilih Sensor'),
                items: sensors
                    .map(
                      (s) => DropdownMenuItem<int>(
                        value: s.id,
                        child: Text(
                          '${s.namaSensor} (${s.lokasiLahan})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _selectedSensorId = v),
                validator: (v) => v == null ? 'Sensor wajib dipilih.' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const ValueKey('laporan_deskripsi_field'),
                controller: _deskripsiCtrl,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi Kondisi Sensor',
                  alignLabelWithHint: true,
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Deskripsi kondisi wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 16),
              Text(
                'File Bukti (jpg, png, pdf — maksimal 2 MB)',
                style: Theme.of(context)
                    .textTheme
                    .labelLarge
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const ValueKey('pick_evidence_btn'),
                onPressed: _pickFile,
                icon: const Icon(Icons.upload_file_outlined),
                label: Text(
                  _pickedFile == null
                      ? 'Pilih File Bukti'
                      : 'Ganti File (${_pickedFile!.name})',
                ),
              ),
              if (_pickedFile != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.attach_file, size: 18, color: scheme.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${_pickedFile!.name} (${_pickedFile!.formattedSize})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => setState(() => _pickedFile = null),
                        icon: const Icon(Icons.close, size: 18),
                      ),
                    ],
                  ),
                ),
              ] else if (_isEdit && widget.laporan?.namaFile != null) ...[
                const SizedBox(height: 6),
                Text(
                  'File saat ini: ${widget.laporan!.namaFile}',
                  style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
                ),
              ],
              if (_fileError != null) ...[
                const SizedBox(height: 6),
                Text(
                  _fileError!,
                  style: TextStyle(color: scheme.error, fontSize: 12.5),
                ),
              ],
              const SizedBox(height: 22),
              FilledButton(
                key: const ValueKey('laporan_submit_btn'),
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
                        _isEdit ? 'Simpan Perubahan' : 'Kirim Laporan',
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
