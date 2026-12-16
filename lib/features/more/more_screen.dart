import 'package:flutter/material.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../services/backup_service.dart';
import '../../widgets/ui_kit.dart';
import 'budgets_screen.dart';
import 'debts_screen.dart';

class MoreScreen extends StatefulWidget {
  const MoreScreen({super.key});

  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  bool _busy = false;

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
              setState(() {});
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _addCategory() async {
    TxType type = TxType.expense;
    final ctrl = TextEditingController();
    int color = kCategoryColors.first;
    String icon = 'shopping';

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(
              20, 4, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Tambah Kategori',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              SegmentedButton<TxType>(
                segments: const [
                  ButtonSegment(value: TxType.income, label: Text('Terima')),
                  ButtonSegment(value: TxType.expense, label: Text('Bayar')),
                ],
                selected: {type},
                onSelectionChanged: (s) => setModal(() => type = s.first),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nama Kategori'),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: kCategoryColors.take(8).map((c) {
                  return GestureDetector(
                    onTap: () => setModal(() => color = c),
                    child: CircleAvatar(
                      radius: 15,
                      backgroundColor: Color(c),
                      child: color == c
                          ? const Icon(Icons.check,
                              size: 16, color: Colors.white)
                          : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () async {
                  if (ctrl.text.trim().isEmpty) return;
                  await Repository.instance.saveCategory(Category(
                    name: ctrl.text.trim(),
                    type: type,
                    icon: icon,
                    color: color,
                  ));
                  AppState.instance.dataChanged();
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Kategori ditambahkan')),
                    );
                  }
                },
                child: const Text('Simpan Kategori'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _addPaymentMethod() async {
    final ctrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambah Metode Pembayaran'),
        content: TextField(
          controller: ctrl,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Mis. GoPay, BCA, OVO'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(88, 42)),
            onPressed: () async {
              if (ctrl.text.trim().isEmpty) return;
              await Repository.instance.savePaymentMethod(
                PaymentMethod(name: ctrl.text.trim(), icon: 'ewallet'),
              );
              AppState.instance.dataChanged();
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Metode pembayaran ditambahkan')),
                );
              }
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
            const SizedBox(height: 16),

            // Pintasan fitur
            SoftCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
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
                    subtitle: 'Catat pinjaman, cicilan & jatuh tempo',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const DebtsScreen()),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Data Master
            SoftCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  _MenuTile(
                    icon: Icons.category_rounded,
                    color: AppColors.primary,
                    title: 'Tambah Kategori Custom',
                    subtitle: 'Kategori pemasukan atau pengeluaran baru',
                    onTap: _addCategory,
                  ),
                  const Divider(height: 1, indent: 64),
                  _MenuTile(
                    icon: Icons.account_balance_wallet_rounded,
                    color: AppColors.warning,
                    title: 'Tambah Metode Pembayaran',
                    subtitle: 'Mis. GoPay, OVO, BCA, Mandiri',
                    onTap: _addPaymentMethod,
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

            // Preferensi
            SoftCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  _MenuTile(
                    icon: Icons.person_outline_rounded,
                    color: AppColors.primary,
                    title: 'Nama Pengguna',
                    subtitle: AppState.instance.userName,
                    onTap: _editName,
                  ),
                  const Divider(height: 1, indent: 64),
                  ListTile(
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
                          setState(() {});
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                'Dompetku · 100% Offline & Ringan',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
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
