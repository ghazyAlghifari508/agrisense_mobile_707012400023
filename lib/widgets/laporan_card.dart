import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/api_config.dart';
import '../models/laporan.dart';
import '../utils/date_formatter.dart';
import 'app_feedback.dart';

/// Kartu laporan kondisi sensor dengan aksi Lihat Bukti, Ubah, dan Hapus.
class LaporanCard extends StatelessWidget {
  const LaporanCard({
    super.key,
    required this.laporan,
    this.showReporter = false,
    this.onEdit,
    this.onDelete,
  });

  final Laporan laporan;
  final bool showReporter;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  Future<void> _openEvidence(BuildContext context) async {
    final resolved = ApiConfig.resolveUrl(laporan.fileUrl);
    final uri = Uri.tryParse(resolved);
    if (uri == null || resolved.isEmpty) {
      showAppSnackBar(context, 'URL bukti tidak tersedia.', isError: true);
      return;
    }
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      showAppSnackBar(context, 'Tidak dapat membuka berkas bukti.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final hasFile = laporan.fileUrl != null && laporan.fileUrl!.trim().isNotEmpty;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              laporan.sensor?.namaSensor ?? 'Sensor #${laporan.sensorId}',
              style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            if (showReporter && laporan.user != null) ...[
              _DetailLine(
                icon: Icons.person_outline,
                text: 'Petani: ${laporan.user!.name}',
              ),
              const SizedBox(height: 3),
            ],
            if (laporan.sensor?.lokasiLahan != null &&
                laporan.sensor!.lokasiLahan.isNotEmpty) ...[
              _DetailLine(
                icon: Icons.landscape_outlined,
                text: laporan.sensor!.lokasiLahan,
              ),
              const SizedBox(height: 3),
            ],
            _DetailLine(
              icon: Icons.notes_outlined,
              text: laporan.deskripsiLaporan,
              maxLines: 3,
            ),
            const SizedBox(height: 3),
            _DetailLine(
              icon: Icons.schedule_outlined,
              text: formatDateTime(laporan.createdAt),
            ),
            if (hasFile || onEdit != null || onDelete != null) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (hasFile)
                    OutlinedButton.icon(
                      onPressed: () => _openEvidence(context),
                      icon: const Icon(Icons.open_in_new, size: 16),
                      label: const Text('Lihat Bukti'),
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  if (onEdit != null)
                    OutlinedButton.icon(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text('Ubah'),
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  if (onDelete != null)
                    OutlinedButton.icon(
                      onPressed: onDelete,
                      icon: Icon(Icons.delete_outline, size: 16, color: scheme.error),
                      label: Text('Hapus', style: TextStyle(color: scheme.error)),
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({
    required this.icon,
    required this.text,
    this.maxLines = 1,
  });

  final IconData icon;
  final String text;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 15, color: color),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, color: color),
          ),
        ),
      ],
    );
  }
}
