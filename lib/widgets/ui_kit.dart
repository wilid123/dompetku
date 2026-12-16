import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/format.dart';
import '../data/models.dart';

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
