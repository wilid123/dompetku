import 'package:flutter/material.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../services/backup_service.dart';
import '../../widgets/ui_kit.dart';
import '../quick_scan/scan_bridge.dart';
import '../quick_scan/scan_settings.dart';
import 'budgets_screen.dart';
import 'debts_screen.dart';
import 'manage_master_screen.dart';

class MoreScreen extends StatefulWidget {
  const MoreScreen({super.key});

  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    AppState.instance.addListener(_refresh);
  }

  @override
  void dispose() {
    AppState.instance.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  Future<void> _editName() async {
    final ctrl = TextEditingController(text: AppState.instance.userName);
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nama Pengguna'),
        content: TextField(
          controller: ctrl,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Masukkan nama Anda'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(88, 42)),
            onPressed: () async {
              await AppState.instance.setUserName(ctrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _doBackup() async {
    setState(() => _busy = true);
    try {
      await BackupService.exportBackup();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal backup: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _doRestore() async {
    setState(() => _busy = true);
    try {
      final ok = await BackupService.restoreFromZip();
      if (ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Data berhasil dipulihkan dari backup')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal restore: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mode = AppState.instance.themeMode;
    return SoftBlueHeaderBackground(
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
          children: [
            const Text(
              'Lainnya',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),

            // Kartu Profil (Foto profil + Nama)
            SoftCard(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const UserAvatar(radius: 30),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppState.instance.userName,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Tap foto untuk mengganti profil',
                          style: TextStyle(
                            fontSize: 12,
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Ubah Nama',
                    onPressed: _editName,
                    icon: const Icon(Icons.edit_rounded,
                        color: AppColors.primary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Pintasan fitur
            SoftCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  if (supportsScan) ...[
                    _MenuTile(
                      icon: Icons.document_scanner_outlined,
                      color: AppColors.primary,
                      title: 'Quick Scan',
                      subtitle: isAndroidScan ? 'Pindai nominal dan atur tombol melayang' : 'Pindai nominal dari gambar',
                      onTap: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => const ScanSettings()),
                      ),
                    ),
                    const Divider(height: 1, indent: 64),
                  ],
                  _MenuTile(
                    icon: Icons.donut_large_rounded,
                    color: AppColors.purple,
                    title: 'Anggaran Bulanan',
                    subtitle: 'Atur batas pengeluaran per kategori',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const BudgetsScreen()),
                    ),
                  ),
                  const Divider(height: 1, indent: 64),
                  _MenuTile(
                    icon: Icons.handshake_rounded,
                    color: AppColors.income,
                    title: 'Hutang & Piutang',
                    subtitle: 'Catat pinjaman & cicilan',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const DebtsScreen()),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Kelola Data Master (Lihat, Tambah, Edit, Hapus)
            SoftCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  _MenuTile(
                    icon: Icons.category_rounded,
                    color: AppColors.primary,
                    title: 'Kelola Kategori',
                    subtitle: 'Tambah, ubah warna/ikon, atau hapus kategori',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const ManageCategoriesScreen()),
                    ),
                  ),
                  const Divider(height: 1, indent: 64),
                  _MenuTile(
                    icon: Icons.account_balance_wallet_rounded,
                    color: AppColors.warning,
                    title: 'Kelola Metode Pembayaran',
                    subtitle: 'Tunai, Transfer, QRIS, E-Wallet, Kartu, dll.',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const ManagePaymentMethodsScreen()),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Backup & Restore Offline
            SoftCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  _MenuTile(
                    icon: Icons.backup_rounded,
                    color: AppColors.primary,
                    title: 'Backup Data (ZIP)',
                    subtitle: 'Simpan database & foto bukti ke file',
                    onTap: _busy ? null : _doBackup,
                  ),
                  const Divider(height: 1, indent: 64),
                  _MenuTile(
                    icon: Icons.restore_rounded,
                    color: AppColors.income,
                    title: 'Restore dari Backup',
                    subtitle: 'Pulihkan data dari file ZIP backup',
                    onTap: _busy ? null : _doRestore,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Preferensi Tema
            SoftCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.primary.withValues(alpha: 0.14),
                  child: const Icon(Icons.dark_mode_rounded,
                      color: AppColors.primary, size: 20),
                ),
                title: const Text('Tema Tampilan',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                trailing: DropdownButton<ThemeMode>(
                  value: mode,
                  underline: const SizedBox.shrink(),
                  items: const [
                    DropdownMenuItem(
                        value: ThemeMode.light, child: Text('Terang')),
                    DropdownMenuItem(
                        value: ThemeMode.dark, child: Text('Gelap')),
                    DropdownMenuItem(
                        value: ThemeMode.system, child: Text('Sistem')),
                  ],
                  onChanged: (m) {
                    if (m != null) {
                      AppState.instance.setThemeMode(m);
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 18),
            Center(
              child: Column(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: softShadow(context),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.asset(
                      'assets/icon/wallet_mark.png',
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Dompetku · 100% Offline & Ringan',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _MenuTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.14),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing: const Icon(Icons.chevron_right_rounded),
    );
  }
}
