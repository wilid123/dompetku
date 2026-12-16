import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

final NumberFormat _rp =
    NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
final NumberFormat _plain = NumberFormat.decimalPattern('id_ID');

/// Format Rupiah, mis. `Rp 1.250.000` atau `-Rp 50.000`.
String rupiah(int v) => v < 0 ? '-${_rp.format(-v)}' : _rp.format(v);

/// Rupiah dengan tanda +/-, sesuai jenis transaksi.
String rupiahSigned(int v, {required bool income}) =>
    '${income ? '+' : '-'}${_rp.format(v.abs())}';

/// Format ringkas untuk grafik: 1,25jt / 350rb.
String rupiahCompact(num v) {
  final a = v.abs();
  String s;
  if (a >= 1e9) {
    s = '${_trim(a / 1e9)}M';
  } else if (a >= 1e6) {
    s = '${_trim(a / 1e6)}jt';
  } else if (a >= 1e3) {
    s = '${_trim(a / 1e3)}rb';
  } else {
    s = a.toStringAsFixed(0);
  }
  return v < 0 ? '-$s' : s;
}

String _trim(num v) {
  var s = v.toStringAsFixed(v >= 100 ? 0 : 1);
  if (s.endsWith('.0')) s = s.substring(0, s.length - 2);
  return s.replaceAll('.', ',');
}

String formatNumber(int v) => _plain.format(v);

String fmtDate(DateTime d) => DateFormat('d MMM yyyy', 'id_ID').format(d);
String fmtDateShort(DateTime d) => DateFormat('d MMM', 'id_ID').format(d);
String fmtDateDay(DateTime d) => DateFormat('EEE, d MMM yyyy', 'id_ID').format(d);
String fmtDateLong(DateTime d) =>
    DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(d);
String fmtMonthYear(DateTime d) => DateFormat('MMMM yyyy', 'id_ID').format(d);
String fmtTime(DateTime d) => DateFormat('HH:mm').format(d);
String fmtDateTime(DateTime d) =>
    DateFormat('d MMM yyyy, HH:mm', 'id_ID').format(d);

DateTime dayStart(DateTime d) => DateTime(d.year, d.month, d.day);
bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Formatter input nominal: menambahkan titik pemisah ribuan saat mengetik.
class ThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue(text: '');
    final trimmed = digits.length > 13 ? digits.substring(0, 13) : digits;
    final text = _plain.format(int.parse(trimmed));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

int parseAmount(String text) =>
    int.tryParse(text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
