import 'dart:math' show sqrt2;
import 'dart:ui' as ui;

import 'package:dompetku/app/app_state.dart';
import 'package:dompetku/app/theme.dart';
import 'package:dompetku/widgets/avatar_crop_dialog.dart';
import 'package:dompetku/widgets/ui_kit.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Foto lebar dengan sisi kiri merah dan sisi kanan biru.
Future<ui.Image> _testPhoto() async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawColor(const Color(0xffff0000), BlendMode.src);
  canvas.drawRect(
    const Rect.fromLTWH(100, 0, 100, 100),
    Paint()..color = const Color(0xff0000ff),
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(200, 100);
  picture.dispose();
  return image;
}

void main() {
  testWidgets('Bingkai putih avatar tetap bulat di Beranda dan Lainnya', (
    tester,
  ) async {
    final state = AppState.instance;
    final previous = state.avatarPath;
    addTearDown(() => state.avatarPath = previous);
    final photo = (await tester.runAsync(_testPhoto))!;
    addTearDown(photo.dispose);
    final bytes = (await tester.runAsync(
      () => renderAvatar(photo, const Rect.fromLTWH(100, 0, 100, 100)),
    ))!;
    state.avatarPath = Uri.dataFromBytes(
      bytes,
      mimeType: 'image/png',
    ).toString();

    for (final radius in [26.0, 30.0]) {
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: RepaintBoundary(
              key: key,
              child: UserAvatar(radius: radius),
            ),
          ),
        ),
      );
      // Di Chrome, decoding gambar perlu giliran event browser dan frame Flutter.
      final raw = find.byType(RawImage);
      for (
        var i = 0;
        i < 50 && tester.widget<RawImage>(raw).image == null;
        i++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      expect(tester.widget<RawImage>(raw).image, isNotNull);
      await tester.pumpAndSettle();
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(key),
      );
      await tester.runAsync(() async {
        final shot = await boundary.toImage(pixelRatio: 3);
        final pixels = (await shot.toByteData())!;
        final center = shot.width ~/ 2;
        int pixel(int x, int y) => pixels.getUint32(4 * (y * shot.width + x));
        // Bagian tengah biru, bingkai putih di atas dan pada sudut 45 derajat.
        expect(pixel(center, center), 0x0000ffff);
        expect(pixel(center, 3), 0xffffffff);
        final diagonal = (center - (center - 4) / sqrt2).floor();
        expect(pixel(diagonal, diagonal), 0xffffffff);
        shot.dispose();
      });
    }
  });

  Future<Rect?> openCropper(
    WidgetTester tester,
    ui.Image photo,
    bool save,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: buildTheme(Brightness.light), home: const Scaffold()),
    );
    final context = tester.element(find.byType(Scaffold));
    final result = showDialog<Rect>(
      context: context,
      builder: (_) => AvatarCropDialog(image: photo),
    );
    await tester.pumpAndSettle();

    final slider = find.byType(Slider);
    await tester.tap(slider);
    await tester.pumpAndSettle();
    expect(tester.widget<Slider>(slider).value, greaterThan(1));
    await tester.tap(find.byTooltip('Atur ulang'));
    await tester.pumpAndSettle();
    expect(tester.widget<Slider>(slider).value, 1);

    final preview = find.byWidgetPredicate(
      (w) => w is GestureDetector && w.onScaleUpdate != null,
    );
    await tester.drag(preview, const Offset(-400, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text(save ? 'Simpan' : 'Batal'));
    await tester.pumpAndSettle();
    return result;
  }

  testWidgets('Batal tidak menghasilkan foto baru', (tester) async {
    final photo = (await tester.runAsync(_testPhoto))!;
    addTearDown(photo.dispose);
    expect(await openCropper(tester, photo, false), isNull);
  });

  testWidgets('Potongan 1:1 mengikuti geseran tanpa menyimpan bingkai', (
    tester,
  ) async {
    final photo = (await tester.runAsync(_testPhoto))!;
    addTearDown(photo.dispose);
    final crop = (await openCropper(tester, photo, true))!;
    expect(crop, const Rect.fromLTWH(100, 0, 100, 100));
    final png = (await tester.runAsync(() async {
      final bytes = await renderAvatar(photo, crop);
      final image = await decodeImageFromList(bytes);
      expect(image.width, 384);
      expect(image.height, image.width);
      final pixels = (await image.toByteData())!;
      // Kedua sudut harus biru penuh, tanpa ruang kosong atau lapisan gelap.
      expect(pixels.getUint32(16), 0x0000ffff);
      expect(pixels.getUint32(pixels.lengthInBytes - 4), 0x0000ffff);
      image.dispose();
      return bytes;
    }))!;
    if (kIsWeb) {
      SharedPreferences.setMockInitialValues({});
      await AppState.instance.setAvatar(png);
      await AppState.instance.load();
      final uri = UriData.parse(AppState.instance.avatarPath!);
      expect(uri.mimeType, 'image/png');
      expect(uri.contentAsBytes(), png);
    }
  });
}
