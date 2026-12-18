import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/auth_cubit.dart';
import '../cubits/connectivity_cubit.dart';
import '../cubits/laporan_cubit.dart';
import '../models/laporan.dart';
import '../widgets/app_feedback.dart';
import '../widgets/laporan_card.dart';
import '../widgets/server_error_view.dart';
import 'laporan_form_page.dart';

/// Halaman daftar laporan kondisi sensor dengan proteksi offline pada mutasi.
class LaporanListPage extends StatelessWidget {
  const LaporanListPage({super.key});

  Future<void> _refresh(BuildContext context) async {
    await context.read<LaporanCubit>().loadLaporans();
  }

  Future<void> _confirmDelete(BuildContext context, Laporan item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Laporan'),
        content: const Text('Yakin ingin menghapus laporan kondisi sensor ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const ValueKey('confirm_delete_laporan_btn'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final isOnline = context.read<ConnectivityCubit>().state;
    final res = await context.read<LaporanCubit>().deleteLaporan(
          item.id,
          isOnline: isOnline,
        );
    if (!context.mounted) return;
    showAppSnackBar(context, res.message, isError: !res.ok);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthCubit>().state;
    final state = context.watch<LaporanCubit>().state;
    final isAdmin = auth.isAdmin;
    final userId = auth.user?.id ?? 0;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: _buildBody(context, state, isAdmin, userId),
      floatingActionButton: !isAdmin
          ? FloatingActionButton.extended(
              key: const ValueKey('add_laporan_fab'),
              onPressed: () {
                if (!context.read<ConnectivityCubit>().state) {
                  showAppSnackBar(
                    context,
                    'Perubahan hanya dapat dilakukan saat online',
                    isError: true,
                  );
                  return;
                }
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const LaporanFormPage()),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Kirim Laporan'),
            )
          : null,
    );
  }

  Widget _buildBody(
    BuildContext context,
    LaporanState state,
    bool isAdmin,
    int userId,
  ) {
    if (state.hasServerError && state.items.isEmpty) {
      return ServerErrorView(
        message: state.errorMessage ?? 'Tidak dapat terhubung ke server.',
        onRetry: () => _refresh(context),
      );
    }

    if (state.isLoading && state.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    final title = isAdmin
        ? 'Semua Laporan (${state.items.length})'
        : 'Laporan Saya (${state.items.length})';

    return RefreshIndicator(
      onRefresh: () => _refresh(context),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        children: [
          Row(
            children: [
              Icon(Icons.info_outline,
                  size: 18, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (state.items.isEmpty)
            EmptyStateView(
              icon: Icons.report_outlined,
              message: isAdmin
                  ? 'Belum ada laporan yang masuk.'
                  : 'Anda belum mengirim laporan kondisi sensor.',
            )
          else
            for (final item in state.items) ...[
              LaporanCard(
                laporan: item,
                showReporter: isAdmin,
                onEdit: (!isAdmin || item.userId == userId)
                    ? () {
                        if (!context.read<ConnectivityCubit>().state) {
                          showAppSnackBar(
                            context,
                            'Perubahan hanya dapat dilakukan saat online',
                            isError: true,
                          );
                          return;
                        }
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => LaporanFormPage(laporan: item),
                          ),
                        );
                      }
                    : null,
                onDelete: (isAdmin || item.userId == userId)
                    ? () => _confirmDelete(context, item)
                    : null,
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}
