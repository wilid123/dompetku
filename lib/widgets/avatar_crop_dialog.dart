import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

Future<Uint8List?> showAvatarCropDialog(
  BuildContext context,
  Uint8List bytes,
) async {
  final image = await decodeImageFromList(bytes);
  try {
    if (!context.mounted) return null;
    final route = DialogRoute<Rect>(
      context: context,
      builder: (_) => AvatarCropDialog(image: image),
    );
    final crop = await Navigator.of(context, rootNavigator: true).push(route);
    // Pratinjau masih memakai gambar selama animasi penutupan dialog.
    await route.completed;
    if (crop == null) return null;
    return await renderAvatar(image, crop);
  } finally {
    image.dispose();
  }
}

Future<Uint8List> renderAvatar(ui.Image image, Rect crop) async {
  const side = 384;
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawImageRect(
    image,
    crop,
    Offset.zero & Size.square(side.toDouble()),
    Paint()..filterQuality = FilterQuality.medium,
  );
  final picture = recorder.endRecording();
  ui.Image? avatar;
  try {
    avatar = await picture.toImage(side, side);
    final data = await avatar.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) throw StateError('Gagal memproses foto.');
    return Uint8List.sublistView(data);
  } finally {
    avatar?.dispose();
    picture.dispose();
  }
}

class AvatarCropDialog extends StatefulWidget {
  const AvatarCropDialog({super.key, required this.image});

  final ui.Image image;

  @override
  State<AvatarCropDialog> createState() => _AvatarCropDialogState();
}

class _AvatarCropDialogState extends State<AvatarCropDialog> {
  static const _maxZoom = 4.0;
  late final _size = Size(
    widget.image.width.toDouble(),
    widget.image.height.toDouble(),
  );
  late Offset _center = _size.center(Offset.zero);
  double _zoom = 1;
  double _startZoom = 1;

  Rect get _crop {
    final side = _size.shortestSide / _zoom;
    return Rect.fromCenter(center: _center, width: side, height: side);
  }

  // Posisi disimpan dalam piksel foto asli agar hasil sama dengan pratinjau.
  void _adjust(double zoom, Offset center) {
    final half = _size.shortestSide / zoom / 2;
    setState(() {
      _zoom = zoom;
      _center = Offset(
        center.dx.clamp(half, _size.width - half),
        center.dy.clamp(half, _size.height - half),
      );
    });
  }

  void _onScale(ScaleUpdateDetails details, double width) {
    final zoom = (_startZoom * details.scale).clamp(1.0, _maxZoom);
    final focal = details.localFocalPoint - Offset(width / 2, width / 2);
    final before = (focal - details.focalPointDelta) * (_crop.width / width);
    final after = focal * (_size.shortestSide / zoom / width);
    _adjust(zoom, _center + before - after);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Atur Foto Profil',
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Atur ulang',
                    icon: const Icon(Icons.restart_alt_rounded),
                    onPressed: () => _adjust(1, _size.center(Offset.zero)),
                  ),
                ],
              ),
              Text(
                'Geser dan perbesar foto agar pas di lingkaran.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) => MouseRegion(
                  cursor: SystemMouseCursors.move,
                  child: GestureDetector(
                    onScaleStart: (_) => _startZoom = _zoom,
                    onScaleUpdate: (details) =>
                        _onScale(details, constraints.maxWidth),
                    child: CustomPaint(
                      size: Size.square(constraints.maxWidth),
                      painter: _AvatarPreview(widget.image, _crop),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  const Icon(Icons.zoom_out_rounded),
                  Expanded(
                    child: Slider(
                      min: 1,
                      max: _maxZoom,
                      value: _zoom,
                      semanticFormatterCallback: (v) => '${(v * 100).round()}%',
                      onChanged: (v) => _adjust(v, _center),
                    ),
                  ),
                  const Icon(Icons.zoom_in_rounded),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context, _crop),
                      child: const Text('Simpan'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AvatarPreview extends CustomPainter {
  const _AvatarPreview(this.image, this.crop);

  final ui.Image image;
  final Rect crop;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawImageRect(
      image,
      crop,
      bounds,
      Paint()..filterQuality = FilterQuality.medium,
    );
    final mask = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(bounds)
      ..addOval(bounds);
    canvas.drawPath(mask, Paint()..color = Colors.black54);
    canvas.drawOval(
      bounds.deflate(1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_AvatarPreview old) =>
      old.crop != crop || old.image != image;
}
