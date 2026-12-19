import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../app/app_state.dart';
import '../app/theme.dart';
import '../core/format.dart';
import '../data/models.dart';
import 'avatar_crop_dialog.dart';
import 'receipt_image.dart';

/// Kartu putih membulat (radius 24) dengan bayangan lembut sesuai desain referensi.
class SoftCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final double radius;
  final VoidCallback? onTap;

  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color,
    this.radius = 24,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = color ?? Theme.of(context).cardTheme.color ?? Colors.white;
    final box = Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: softShadow(context),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(radius),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(radius),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
    return box;
  }
}

/// Tombol ikon bulat putih di header (kembali, filter, notifikasi, dsb).
class CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool hasBadge;

  const CircleIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.hasBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: dark ? AppColors.cardDark : Colors.white,
      shape: const CircleBorder(),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: softShadow(context),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(icon, size: 21),
              if (hasBadge)
                Positioned(
                  right: 10,
                  top: 10,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.expense,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Chip pastel berbentuk pil dengan ikon dalam lingkaran putih di kiri.
class PastelChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color bgColor;
  final Color fgColor;
  final bool selected;
  final VoidCallback? onTap;

  const PastelChip({
    super.key,
    required this.label,
    required this.icon,
    required this.bgColor,
    required this.fgColor,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeBg = selected ? AppColors.primary : bgColor;
    final activeText = selected ? Colors.white : fgColor;
    return Material(
      color: activeBg,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 16, color: selected ? AppColors.primary : fgColor),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                  color: activeText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Baris transaksi untuk Beranda, Kalender, dan pencarian.
class TxnTile extends StatelessWidget {
  final Txn txn;
  final VoidCallback? onTap;

  const TxnTile({super.key, required this.txn, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = Color(txn.categoryColor);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SoftCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      radius: 20,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: c.withValues(alpha: dark ? 0.25 : 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(iconFor(txn.categoryIcon), color: c, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        txn.note.isNotEmpty ? txn.note : txn.categoryName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                    if (txn.attachmentCount > 0) ...[
                      const SizedBox(width: 6),
                      Icon(Icons.attach_file_rounded,
                          size: 15, color: Theme.of(context).colorScheme.primary),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Text(
                      txn.categoryName,
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (txn.paymentMethodName.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: dark
                              ? Colors.white.withValues(alpha: 0.08)
                              : AppColors.canvasLight,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          txn.paymentMethodName,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(width: 6),
                    Text(
                      fmtTime(txn.date),
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            rupiahSigned(txn.amount, income: txn.isIncome),
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14.5,
              color: txn.isIncome ? AppColors.income : AppColors.expense,
            ),
          ),
        ],
      ),
    );
  }
}

/// Navigasi bawah mengambang berbentuk pil (5 ikon) sesuai desain referensi.
class FloatingPillNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const FloatingPillNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const _icons = [
    (Icons.home_rounded, 'Beranda'),
    (Icons.calendar_month_rounded, 'Kalender'),
    (Icons.receipt_long_rounded, 'Tagihan'),
    (Icons.pie_chart_rounded, 'Laporan'),
    (Icons.grid_view_rounded, 'Lainnya'),
  ];

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 0, 28, 14),
        child: Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: dark ? AppColors.cardDark : Colors.white,
            borderRadius: BorderRadius.circular(999),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: dark ? 0.35 : 0.10),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(_icons.length, (i) {
              final active = i == currentIndex;
              return Tooltip(
                message: _icons[i].$2,
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: () => onTap(i),
                    behavior: HitTestBehavior.opaque,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: active ? AppColors.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        _icons[i].$1,
                        color: active
                            ? Colors.white
                            : (dark ? Colors.white60 : const Color(0xFF94A3B8)),
                        size: 23,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

/// Latar gradien biru muda di bagian atas halaman.
class SoftBlueHeaderBackground extends StatelessWidget {
  final Widget child;
  const SoftBlueHeaderBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: dark
              ? [const Color(0xFF1E3A5F), AppColors.canvasDark]
              : [AppColors.headerTop, AppColors.headerBottom, AppColors.canvasLight],
          stops: dark ? const [0.0, 0.45] : const [0.0, 0.32, 0.6],
        ),
      ),
      child: child,
    );
  }
}

/// Avatar profil pengguna: menampilkan foto yang diunggah atau huruf inisial.
class UserAvatar extends StatelessWidget {
  final double radius;
  final VoidCallback? onTap;
  final bool showEditBadge;

  const UserAvatar({
    super.key,
    this.radius = 25,
    this.onTap,
    this.showEditBadge = true,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
        final name = AppState.instance.userName;
        final path = AppState.instance.avatarPath;
        final size = radius * 2;
        return GestureDetector(
          onTap: onTap ?? () => showAvatarPickerSheet(context),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary,
                  border: Border.all(color: Colors.white, width: 2.5),
                  boxShadow: softShadow(context),
                ),
                child: path != null && path.isNotEmpty
                    ? ClipOval(
                        child: ReceiptImage(
                          key: ValueKey(path),
                          source: path,
                        ),
                      )
                    : Center(
                        child: Text(
                          name.isNotEmpty ? name[0].toUpperCase() : 'W',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: radius * 0.82,
                          ),
                        ),
                      ),
              ),
              if (showEditBadge)
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: softShadow(context),
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      size: 11.5,
                      color: AppColors.primary,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Bottom sheet untuk mengunggah atau menghapus foto profil pengguna.
Future<void> showAvatarPickerSheet(BuildContext context) async {
  final picker = ImagePicker();
  final hasAvatar = (AppState.instance.avatarPath ?? '').isNotEmpty;

  Future<void> pick(ImageSource source) async {
    try {
      final file = await picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 95,
      );
      if (file == null || !context.mounted) return;
      final bytes = await file.readAsBytes();
      if (!context.mounted) return;
      final cropped = await showAvatarCropDialog(context, bytes);
      if (cropped != null) await AppState.instance.setAvatar(cropped);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengubah foto profil: $e')),
        );
      }
    }
  }

  await showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Foto Profil',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.primarySoft,
                child: Icon(Icons.photo_library_rounded,
                    color: AppColors.primary),
              ),
              title: const Text('Pilih dari Galeri',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              onTap: () async {
                Navigator.pop(ctx);
                await pick(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.purplePastel,
                child: Icon(Icons.camera_alt_rounded, color: AppColors.purple),
              ),
              title: const Text('Ambil dari Kamera',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              onTap: () async {
                Navigator.pop(ctx);
                await pick(ImageSource.camera);
              },
            ),
            if (hasAvatar)
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.expensePastel,
                  child: Icon(Icons.delete_outline_rounded,
                      color: AppColors.expense),
                ),
                title: const Text('Hapus Foto Profil',
                    style: TextStyle(
                        fontWeight: FontWeight.w600, color: AppColors.expense)),
                onTap: () async {
                  Navigator.pop(ctx);
                  await AppState.instance.clearAvatar();
                },
              ),
          ],
        ),
      ),
    ),
  );
}
