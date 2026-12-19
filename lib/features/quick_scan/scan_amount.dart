import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'ocr_native.dart' if (dart.library.js_interop) 'ocr_web.dart' as engine;

class ScanAmount {
  const ScanAmount(this.amount, this.bounds);
  final int amount;
  // Fraction of the screenshot, independent of its display size.
  final Rect bounds;
}

int suggestedAmount(List<ScanAmount> amounts) {
  if (amounts.isEmpty) return 0;
  // Prefer the large headline amount over smaller voucher prices.
  return amounts
      .reduce((a, b) => b.bounds.height > a.bounds.height ? b : a)
      .amount;
}

Future<List<ScanAmount>> readAmounts(Uint8List bytes, bool cropped) async {
  final json = await engine
      .recognize(bytes, cropped)
      .timeout(const Duration(seconds: 35));
  return parseAmounts(json, cropped: cropped);
}

final _money = RegExp(
  r'^(?:rp\.?)?(\d{1,3}(?:[.,]\d{3})+|\d{1,13})(?:[,.]00)?$',
  caseSensitive: false,
);

List<ScanAmount> parseAmounts(String json, {bool cropped = false}) {
  final results = <ScanAmount>[];
  for (final line in jsonDecode(json) as List) {
    final words = line as List;
    for (int i = 0; i < words.length; i++) {
      String text = (words[i][0] as String).replaceAll(RegExp(r'\s+'), '');
      Rect bounds = _box(words[i]);
      // Rp and the number are often two OCR words with different font sizes.
      if (RegExp(r'^rp\.?$', caseSensitive: false).hasMatch(text) &&
          i + 1 < words.length) {
        text += words[++i][0] as String;
        bounds = bounds.expandToInclude(_box(words[i]));
      }
      if (RegExp(r'^rp[Il|]$', caseSensitive: false).hasMatch(text)) {
        text = 'Rp1';
      }
      final match = _money.firstMatch(text);
      if (match == null || bounds.isEmpty) continue;
      final number = match[1]!;
      final digits = number.replaceAll(RegExp('[.,]'), '');
      if (digits.length > 13 || digits.startsWith('0')) continue;
      if (!cropped && !text.toLowerCase().startsWith('rp')) {
        if (words.length != 1 || (number == digits && digits.length < 3)) {
          continue;
        }
        if (RegExp(r'^(19|20)\d\d$').hasMatch(digits)) continue;
      }
      results.add(ScanAmount(int.parse(digits), bounds));
    }
  }
  return results..sort((a, b) => a.bounds.top.compareTo(b.bounds.top));
}

Rect _box(List word) {
  double at(int i) => (word[i] as num).toDouble().clamp(0.0, 1.0);
  return Rect.fromLTRB(at(1), at(2), at(3), at(4));
}
