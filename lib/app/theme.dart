import 'package:flutter/material.dart';

/// Ikon kategori & metode pembayaran (key string agar tree-shaking aman).
const Map<String, IconData> kCategoryIcons = {
  'salary': Icons.work_rounded,
  'bonus': Icons.card_giftcard_rounded,
  'sales': Icons.storefront_rounded,
  'transfer_in': Icons.call_received_rounded,
  'savings': Icons.savings_rounded,
  'invest': Icons.trending_up_rounded,
  'other_in': Icons.add_circle_rounded,
  'food': Icons.restaurant_rounded,
  'coffee': Icons.local_cafe_rounded,
  'transport': Icons.directions_car_rounded,
  'fuel': Icons.local_gas_station_rounded,
  'shopping': Icons.shopping_bag_rounded,
  'groceries': Icons.shopping_cart_rounded,
  'bill': Icons.receipt_long_rounded,
  'electric': Icons.bolt_rounded,
  'water': Icons.water_drop_rounded,
  'wifi': Icons.wifi_rounded,
  'phone': Icons.smartphone_rounded,
  'home': Icons.home_rounded,
  'health': Icons.local_hospital_rounded,
  'fun': Icons.movie_rounded,
  'education': Icons.school_rounded,
  'family': Icons.family_restroom_rounded,
  'gift': Icons.redeem_rounded,
  'pet': Icons.pets_rounded,
  'travel': Icons.flight_rounded,
  'transfer_out': Icons.call_made_rounded,
  'debt': Icons.handshake_rounded,
  'other_out': Icons.more_horiz_rounded,
  // Metode pembayaran
  'cash': Icons.payments_rounded,
  'bank': Icons.account_balance_rounded,
  'qris': Icons.qr_code_2_rounded,
  'ewallet': Icons.account_balance_wallet_rounded,
  'card': Icons.credit_card_rounded,
};

IconData iconFor(String? key) => kCategoryIcons[key] ?? Icons.category_rounded;

const List<int> kCategoryColors = [
  0xFF3B82F6, 0xFF0EA5E9, 0xFF22C55E, 0xFF16A34A, 0xFF14B8A6, 0xFFF59E0B,
  0xFFF97316, 0xFFEF4444, 0xFFE11D48, 0xFFEC4899, 0xFF8B5CF6, 0xFF6366F1,
  0xFF64748B, 0xFF0F766E, 0xFF65A30D, 0xFFB45309,
];

/// Palet warna sesuai referensi desain: soft sky-blue, pastel, serba pill.
class AppColors {
  static const primary = Color(0xFF3B82F6);
  static const primarySoft = Color(0xFFDBEAFE);
  static const headerTop = Color(0xFFCFE0FF);
  static const headerBottom = Color(0xFFF4F7FD);
  static const canvasLight = Color(0xFFEEF3FB);
  static const canvasDark = Color(0xFF0F172A);
  static const cardDark = Color(0xFF1E293B);

  static const income = Color(0xFF16A34A);
  static const incomePastel = Color(0xFFDCFCE7);
  static const expense = Color(0xFFDC2626);
  static const expensePastel = Color(0xFFFEE2E2);
  static const purple = Color(0xFF7C3AED);
  static const purplePastel = Color(0xFFEDE9FE);
  static const warning = Color(0xFFF59E0B);
  static const warningPastel = Color(0xFFFEF3C7);
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    brightness: brightness,
    primary: AppColors.primary,
    surface: dark ? AppColors.canvasDark : AppColors.canvasLight,
  );
  final cardColor = dark ? AppColors.cardDark : Colors.white;
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    cardTheme: CardThemeData(
      color: cardColor,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: cardColor,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
  );
}

List<BoxShadow> softShadow(BuildContext context) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  if (dark) return const [];
  return [
    BoxShadow(
      color: const Color(0xFF3B82F6).withValues(alpha: 0.06),
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
  ];
}
