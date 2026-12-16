import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../app/app_state.dart';
import '../core/format.dart';
import '../data/models.dart';
import 'file_saver.dart';

class ExportService {
  static String _safeName(String s) => s
      .replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_')
      .replaceAll(RegExp(r'_+'), '_');

  static Future<void> exportPdf({
    required String periodLabel,
    required List<Txn> txns,
  }) async {
    final totals = Totals.of(txns);
    final catSummary = CategorySummary.of(txns);
    final pmSummary = MethodSummary.of(txns);
    final doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        footer: (ctx) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Halaman ${ctx.pageNumber} / ${ctx.pagesCount}  ·  Dompetku',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
          ),
        ),
        build: (ctx) => [
          pw.Text('LAPORAN KEUANGAN',
              style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blue800)),
          pw.SizedBox(height: 4),
          pw.Text(
            'Pemilik: ${AppState.instance.userName}   ·   Periode: $periodLabel',
            style: const pw.TextStyle(fontSize: 10.5),
          ),
          pw.Text(
            'Dicetak: ${fmtDateTime(DateTime.now())}',
            style: const pw.TextStyle(fontSize: 9.5, color: PdfColors.grey700),
          ),
          pw.SizedBox(height: 14),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColors.blue50,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
              children: [
                _pdfStat(
                    'Total Masuk', rupiah(totals.income), PdfColors.green800),
                _pdfStat(
                    'Total Keluar', rupiah(totals.expense), PdfColors.red800),
                _pdfStat('Selisih', rupiah(totals.net), PdfColors.blue900),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          if (catSummary.isNotEmpty) ...[
            pw.Text('Rekap per Kategori',
                style:
                    pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headerStyle:
                  pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9.5),
              cellStyle: const pw.TextStyle(fontSize: 9.5),
              headerDecoration:
                  const pw.BoxDecoration(color: PdfColors.grey200),
              headers: ['Kategori', 'Jenis', 'Jumlah', 'Total'],
              data: catSummary
                  .map((c) => [
                        c.name,
                        c.type.labelLong,
                        '${c.count}x',
                        rupiah(c.total),
                      ])
                  .toList(),
            ),
            pw.SizedBox(height: 14),
          ],
          if (pmSummary.isNotEmpty) ...[
            pw.Text('Rekap per Metode Pembayaran',
                style:
                    pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headerStyle:
                  pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9.5),
              cellStyle: const pw.TextStyle(fontSize: 9.5),
              headerDecoration:
                  const pw.BoxDecoration(color: PdfColors.grey200),
              headers: ['Metode', 'Masuk', 'Keluar'],
              data: pmSummary
                  .map((m) => [m.name, rupiah(m.income), rupiah(m.expense)])
                  .toList(),
            ),
            pw.SizedBox(height: 14),
          ],
          pw.Text('Rincian Transaksi (${txns.length})',
              style:
                  pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headerStyle:
                pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
            headers: [
              'No',
              'Tanggal',
              'Kategori',
              'Metode',
              'Catatan',
              'Masuk',
              'Keluar'
            ],
            data: List.generate(txns.length, (i) {
              final t = txns[i];
              return [
                '${i + 1}',
                fmtDate(t.date),
                t.categoryName,
                t.paymentMethodName.isEmpty ? '-' : t.paymentMethodName,
                t.note.isEmpty ? '-' : t.note,
                t.isIncome ? rupiah(t.amount) : '-',
                t.isIncome ? '-' : rupiah(t.amount),
              ];
            }),
          ),
        ],
      ),
    );

    final bytes = await doc.save();
    await saveOrShareBytes(
      bytes: bytes,
      filename: 'Laporan_Keuangan_${_safeName(periodLabel)}.pdf',
      mimeType: 'application/pdf',
      subject: 'Laporan Keuangan $periodLabel',
    );
  }

  static pw.Widget _pdfStat(String label, String value, PdfColor color) {
    return pw.Column(
      children: [
        pw.Text(label,
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
        pw.SizedBox(height: 2),
        pw.Text(value,
            style: pw.TextStyle(
                fontSize: 12, fontWeight: pw.FontWeight.bold, color: color)),
      ],
    );
  }

  static Future<void> exportExcel({
    required String periodLabel,
    required List<Txn> txns,
  }) async {
    final totals = Totals.of(txns);
    final catSummary = CategorySummary.of(txns);
    final pmSummary = MethodSummary.of(txns);

    final excel = Excel.createExcel();
    final defaultSheet = excel.getDefaultSheet();

    final s1 = excel['Ringkasan'];
    s1.appendRow([TextCellValue('Laporan Keuangan - Dompetku')]);
    s1.appendRow(
        [TextCellValue('Pemilik'), TextCellValue(AppState.instance.userName)]);
    s1.appendRow([TextCellValue('Periode'), TextCellValue(periodLabel)]);
    s1.appendRow([
      TextCellValue('Dicetak'),
      TextCellValue(fmtDateTime(DateTime.now()))
    ]);
    s1.appendRow([]);
    s1.appendRow([TextCellValue('Total Masuk'), IntCellValue(totals.income)]);
    s1.appendRow([TextCellValue('Total Keluar'), IntCellValue(totals.expense)]);
    s1.appendRow([TextCellValue('Selisih'), IntCellValue(totals.net)]);

    final s2 = excel['Transaksi'];
    s2.appendRow([
      TextCellValue('Tanggal'),
      TextCellValue('Waktu'),
      TextCellValue('Jenis'),
      TextCellValue('Kategori'),
      TextCellValue('Metode'),
      TextCellValue('Catatan'),
      TextCellValue('Nominal'),
      TextCellValue('Ada Bukti'),
    ]);
    for (final t in txns) {
      s2.appendRow([
        TextCellValue(fmtDate(t.date)),
        TextCellValue(fmtTime(t.date)),
        TextCellValue(t.type.labelLong),
        TextCellValue(t.categoryName),
        TextCellValue(t.paymentMethodName),
        TextCellValue(t.note),
        IntCellValue(t.amount),
        TextCellValue(t.attachmentCount > 0 ? 'Ya' : 'Tidak'),
      ]);
    }

    final s3 = excel['Per Kategori'];
    s3.appendRow([
      TextCellValue('Kategori'),
      TextCellValue('Jenis'),
      TextCellValue('Jumlah'),
      TextCellValue('Total'),
    ]);
    for (final c in catSummary) {
      s3.appendRow([
        TextCellValue(c.name),
        TextCellValue(c.type.labelLong),
        IntCellValue(c.count),
        IntCellValue(c.total),
      ]);
    }

    final s4 = excel['Per Metode'];
    s4.appendRow([
      TextCellValue('Metode'),
      TextCellValue('Total Masuk'),
      TextCellValue('Total Keluar'),
    ]);
    for (final m in pmSummary) {
      s4.appendRow([
        TextCellValue(m.name),
        IntCellValue(m.income),
        IntCellValue(m.expense),
      ]);
    }

    if (defaultSheet != null && defaultSheet != 'Ringkasan') {
      excel.delete(defaultSheet);
    }

    final bytes = Uint8List.fromList(excel.encode() ?? const []);
    await saveOrShareBytes(
      bytes: bytes,
      filename: 'Laporan_Keuangan_${_safeName(periodLabel)}.xlsx',
      mimeType:
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      subject: 'Laporan Keuangan $periodLabel',
    );
  }
}
