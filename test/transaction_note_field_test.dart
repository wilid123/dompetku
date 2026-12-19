import 'package:dompetku/data/models.dart';
import 'package:dompetku/data/repository.dart';
import 'package:dompetku/features/transaction/transaction_note_field.dart';
import 'package:dompetku/features/transaction/txn_form_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Catatan bisa dipilih, disaring, dan diedit beberapa baris', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TransactionNoteField(
            controller: controller,
            hintText: 'Catatan',
            history: const [
              'Batagor',
              'Es kelapa',
              'Sate',
              'Roti bakar',
              'Kopi susu gula aren',
              'Siomay',
            ],
          ),
        ),
      ),
    );

    final field = find.byType(TextField);
    expect(find.byType(ListTile), findsNothing);
    await tester.tap(field);
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNothing);
    await tester.enterText(field, '   ');
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNothing);

    await tester.enterText(field, 'a');
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNWidgets(5));
    expect(find.text('Siomay'), findsNothing);
    await tester.enterText(field, '');
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNothing);

    await tester.enterText(field, 'oma');
    await tester.pumpAndSettle();
    expect(find.text('Siomay'), findsOneWidget);
    await tester.enterText(field, 'baT');
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsOneWidget);
    await tester.tap(find.text('Batagor'));
    await tester.pumpAndSettle();
    expect(controller.text, 'Batagor');
    expect(controller.selection.extentOffset, 'Batagor'.length);
    expect(find.byType(ListTile), findsNothing);

    await tester.enterText(field, 'Batagor\nEs teh');
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNothing);
    expect(controller.text, 'Batagor\nEs teh');
  });

  testWidgets('Web menampilkan riwayat per jenis setelah Simpan & Lanjut', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await initializeDateFormatting('id_ID');
    final repo = Repository.instance;
    for (final note in ['  ', 'batagor', ' Batagor ', 'Es teh']) {
      await repo.saveTransaction(
        Txn(
          type: TxType.expense,
          amount: 10000,
          categoryId: 6,
          date: DateTime.now(),
          note: note,
        ),
        [],
      );
    }
    expect(await repo.transactionNotes(TxType.expense), ['Es teh', 'Batagor']);
    expect(await repo.transactionNotes(TxType.income), isEmpty);

    await tester.pumpWidget(const MaterialApp(home: TxnFormScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+10rb'));
    final field = find.descendant(
      of: find.byType(TransactionNoteField),
      matching: find.byType(TextField),
    );
    await tester.enterText(field, 'Siomay');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan & Lanjut'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    expect(await repo.transactionNotes(TxType.expense), [
      'Siomay',
      'Es teh',
      'Batagor',
    ]);
    await tester.tap(field);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
    expect(find.byIcon(Icons.history_rounded), findsNothing);
    await tester.enterText(field, 'si');
    await tester.pumpAndSettle();
    expect(find.text('Siomay'), findsOneWidget);
    expect(find.text('Batagor'), findsNothing);
    await tester.tap(find.text('Siomay'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, 'Siomay');
  }, skip: !kIsWeb);
}
