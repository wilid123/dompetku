import 'package:dompetku/core/format.dart';
import 'package:dompetku/core/period.dart';
import 'package:dompetku/data/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  test('Format Rupiah & compact', () {
    expect(rupiah(1250000), 'Rp 1.250.000');
    expect(rupiah(-50000), '-Rp 50.000');
    expect(rupiahCompact(1500000), '1,5jt');
    expect(rupiahCompact(450000), '450rb');
    expect(parseAmount('Rp 1.250.000'), 1250000);
  });

  test('Periode mingguan dimulai hari Senin', () {
    // 16 Desember 2026 adalah hari Rabu (weekday = 3)
    final p = Period(PeriodType.weekly, DateTime(2026, 12, 16));
    expect(p.start, DateTime(2026, 12, 14)); // Senin
    expect(p.end, DateTime(2026, 12, 21)); // Senin berikutnya (eksklusif)
    expect(p.bucketCount, 7);
  });

  test('Hitung Totals & CategorySummary', () {
    final list = [
      Txn(
        id: 1,
        type: TxType.income,
        amount: 8000000,
        categoryId: 1,
        date: DateTime(2026, 12, 1),
        categoryName: 'Gaji',
      ),
      Txn(
        id: 2,
        type: TxType.expense,
        amount: 450000,
        categoryId: 9,
        date: DateTime(2026, 12, 16),
        categoryName: 'Tagihan',
        paymentMethodName: 'QRIS',
      ),
      Txn(
        id: 3,
        type: TxType.expense,
        amount: 35000,
        categoryId: 6,
        date: DateTime(2026, 12, 16),
        categoryName: 'Makan & Minum',
        paymentMethodName: 'Tunai',
      ),
    ];

    final t = Totals.of(list);
    expect(t.income, 8000000);
    expect(t.expense, 485000);
    expect(t.net, 7515000);

    final cats = CategorySummary.of(list.where((e) => !e.isIncome));
    expect(cats.first.name, 'Tagihan');
    expect(cats.first.total, 450000);
  });
}
