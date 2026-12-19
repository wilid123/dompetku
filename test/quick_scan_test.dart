import 'dart:convert';
import 'dart:ui' as ui;

import 'package:dompetku/app/theme.dart';
import 'package:dompetku/data/models.dart';
import 'package:dompetku/data/repository.dart';
import 'package:dompetku/features/quick_scan/quick_entry.dart';
import 'package:dompetku/features/quick_scan/scan_amount.dart';
import 'package:dompetku/features/quick_scan/scan_page.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Uint8List> _image() async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawColor(Colors.white, BlendMode.src);
  final picture = recorder.endRecording();
  final image = await picture.toImage(200, 400);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  return Uint8List.sublistView(data!);
}

Future<void> _frames(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 400));
  final indicator = find.byType(LinearProgressIndicator, skipOffstage: false);
  for (var i = 0; i < 80 && indicator.evaluate().isNotEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 20));
  }
  expect(indicator, findsNothing);
  await tester.pumpAndSettle();
}

void main() {
  test('Popup prefers headline over promo and allows manual fallback', () {
    expect(
      suggestedAmount(const [
        ScanAmount(1, Rect.fromLTWH(.2, .5, .1, .02)),
        ScanAmount(25000, Rect.fromLTWH(.2, .1, .2, .06)),
      ]),
      25000,
    );
    expect(suggestedAmount([]), 0);
  });
  setUpAll(() => initializeDateFormatting('id_ID'));
  test(
    'Nominal Rp yang terpisah dan nominal promo memiliki posisi berbeda',
    () {
      final result = parseAmounts(
        jsonEncode([
          [
            ['Rp', .30, .2, .4, .3],
            ['25.500,00', .42, .18, .7, .3],
          ],
          [
            ['Rp1', .8, .45, .9, .52],
          ],
          [
            ['15:56', 0, .01, .2, .03],
            ['69%', .9, .01, 1, .03],
          ],
          [
            ['19', .3, .6, .4, .7],
            ['Des', .4, .6, .5, .7],
            ['2026', .6, .6, .7, .7],
          ],
          [
            ['100RB', .65, .8, .9, .9],
          ],
        ]),
      );
      expect(result.map((a) => a.amount), [25500, 1]);
      expect(result.first.bounds, const Rect.fromLTRB(.3, .18, .7, .3));
      expect(result.last.bounds.left, .8);
    },
  );
  test('Nominal pendek tanpa Rp hanya di area manual', () {
    final json = jsonEncode([
      [
        ['1', 0, 0, 1, 1],
      ],
    ]);
    expect(parseAmounts(json), isEmpty);
    expect(parseAmounts(json, cropped: true).single.amount, 1);
    for (final bad in [
      'Rp0',
      'Rp1.5',
      'Rp12,34',
      'Rp12345678901234',
      '-',
      '15:56',
    ]) {
      expect(
        parseAmounts(
          jsonEncode([
            [
              [bad, 0, 0, 1, 1],
            ],
          ]),
        ),
        isEmpty,
      );
    }
  });
  for (final mode in ['tap', 'fallback', 'manual']) {
    final manual = mode != 'tap';
    testWidgets(
      switch (mode) {
        'tap' => 'Ketuk nominal pada bukti',
        'manual' => 'Pilih area dahulu melewati OCR gambar penuh',
        _ => 'Tarik area saat tidak ada hasil OCR',
      },
      (tester) async {
        final calls = <bool>[];
        final bytes = (await tester.runAsync(_image))!;
        await tester.pumpWidget(
          MaterialApp(
            home: const Scaffold(),
            theme: buildTheme(Brightness.light),
          ),
        );
        final context = tester.element(find.byType(Scaffold));
        final result = Navigator.push<int>(
          context,
          MaterialPageRoute(
            builder: (_) => ScanPage(
              bytes: bytes,
              manualFirst: mode == 'manual',
              reader: (input, cropped) async {
                calls.add(cropped);
                if (manual && !cropped) return [];
                if (cropped) expect(input, isNot(equals(bytes)));
                return [const ScanAmount(25000, Rect.fromLTRB(.3, .2, .7, .3))];
              },
            ),
          ),
        );
        await tester.pump();
        await _frames(tester);
        final preview = find.byType(RawImage);
        final rect = tester.getRect(preview);
        if (manual) {
          await tester.dragFrom(
            rect.topLeft + const Offset(16, 20),
            const Offset(120, 65),
          );
          await tester.pump();
          await tester.tap(find.text('Baca area'));
          await tester.pump();
          await _frames(tester);
        } else {
          expect(find.text('Rp 25.000'), findsOneWidget);
          await tester.tapAt(
            Offset(rect.center.dx, rect.top + rect.height * .25),
          );
          await tester.pumpAndSettle();
        }
        expect(find.byType(ScanPage), findsNothing);
        expect(await result, 25000);
        expect(calls, [if (mode != 'manual') false, if (manual) true]);
      },
    );
  }

  testWidgets(
    'Form cepat menunggu konfirmasi, menyimpan jenis, metode, dan lampiran pilihan',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final bytes = (await tester.runAsync(_image))!;
      final repo = Repository.instance;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.light),
          home: const Scaffold(),
        ),
      );
      final context = tester.element(find.byType(Scaffold));
      void open() {
        showModalBottomSheet<int>(
          context: context,
          isScrollControlled: true,
          builder: (_) => QuickEntry(amount: 25000, receipt: bytes),
        );
      }

      open();
      await tester.pumpAndSettle();
      expect(find.text('25.000'), findsOneWidget);
      await tester.tap(find.byTooltip('Tutup'));
      await tester.pumpAndSettle();
      expect(await repo.transactions(), isEmpty);
      open();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Terima'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Uang kembali');
      await tester.tap(find.text('Rincian lainnya'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<PaymentMethod>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('GoPay').last);
      await tester.pumpAndSettle();
      final attach = find.text('Lampirkan gambar lengkap');
      await tester.ensureVisible(attach);
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isFalse,
      );
      await tester.tap(attach);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Simpan'));
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      final txn = (await repo.transactions()).single;
      expect(txn.type, TxType.income);
      expect(txn.paymentMethodName, 'GoPay');
      expect(txn.amount, 25000);
      expect(txn.note, 'Uang kembali');
      expect(txn.attachmentCount, 1);
      showDialog<int>(
        context: tester.element(find.byType(Scaffold)),
        builder: (_) => const Dialog(
          child: SizedBox(
            width: 320,
            child: QuickEntry(amount: 12000, compact: true),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('E-Wallet'), findsOneWidget);
      expect(find.text('Rincian lainnya'), findsNothing);
      await tester.enterText(find.byType(TextField).last, 'Batagor');
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      final scanned = (await repo.transactions()).singleWhere(
        (t) => t.note == 'Batagor',
      );
      expect(scanned.paymentMethodName, 'E-Wallet');
      expect(scanned.type, TxType.expense);
      expect(scanned.amount, 12000);
    },
    skip: !kIsWeb,
  );
}
