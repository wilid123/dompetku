import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/format.dart';
import 'scan_amount.dart';

class ScanPage extends StatefulWidget {
  const ScanPage({
    super.key,
    required this.bytes,
    this.reader = readAmounts,
    this.manualFirst = false,
  });
  final bool manualFirst;
  final Uint8List bytes;
  final Future<List<ScanAmount>> Function(Uint8List, bool) reader;

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  ui.Image? _image;
  bool _busy = true;
  bool _manual = false;
  List<ScanAmount> _amounts = [];
  String? _error;
  Rect? _region;
  Offset? _origin;
  bool _moving = false;

  @override
  void initState() {
    super.initState();
    _scan(chooseArea: widget.manualFirst);
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  Future<Uint8List> _crop(ui.Image image, Rect region) async {
    final crop = _scale(
      region,
      Size(image.width.toDouble(), image.height.toDouble()),
    );
    final recorder = ui.PictureRecorder();
    Canvas(
      recorder,
    ).drawImageRect(image, crop, Offset.zero & crop.size, Paint());
    final picture = recorder.endRecording();
    ui.Image? result;
    try {
      result = await picture.toImage(crop.width.ceil(), crop.height.ceil());
      final png = await result.toByteData(format: ui.ImageByteFormat.png);
      return Uint8List.sublistView(png!);
    } finally {
      result?.dispose();
      picture.dispose();
    }
  }

  Future<void> _scan({Rect? region, bool chooseArea = false}) async {
    setState(() {
      _busy = true;
      _error = null;
      _amounts = [];
    });
    try {
      if (_image == null) {
        final image = await decodeImageFromList(widget.bytes);
        if (!mounted) {
          image.dispose();
          return;
        }
        setState(() => _image = image);
      }
      if (chooseArea) {
        _manual = true;
        return;
      }
      final bytes = region == null
          ? widget.bytes
          : await _crop(_image!, region);
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      final amounts = await widget.reader(bytes, region != null);
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      if (region != null && amounts.length == 1) {
        Navigator.pop(context, amounts.single.amount);
        return;
      }
      if (amounts.isEmpty) {
        _manual = true;
        _error =
            'Nominal belum terbaca. Tandai angka lebih dekat atau ketik sendiri.';
      } else {
        _manual = false;
        _amounts = region == null
            ? amounts
            : [
                for (final a in amounts)
                  ScanAmount(
                    a.amount,
                    _scale(a.bounds, region.size).shift(region.topLeft),
                  ),
              ];
      }
    } catch (_) {
      _manual = true;
      _error = _image == null
          ? 'Gambar tidak bisa dibuka. Coba gambar lain atau ketik nominal.'
          : 'Pemindaian gagal. Coba pilih area atau ketik nominal.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Rect _scale(Rect r, Size size) => Rect.fromLTRB(
    r.left * size.width,
    r.top * size.height,
    r.right * size.width,
    r.bottom * size.height,
  );

  Widget _preview(ui.Image image, Size size) {
    Offset relative(Offset p) => Offset(
      (p.dx / size.width).clamp(0, 1),
      (p.dy / size.height).clamp(0, 1),
    );
    final editing = _manual && !_busy;
    final selection = _region;
    return SizedBox.fromSize(
      size: size,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanDown: !editing
            ? null
            : (d) {
                _origin = relative(d.localPosition);
                _moving = _region?.contains(_origin!) ?? false;
              },
        onPanUpdate: !editing
            ? null
            : (d) {
                final p = relative(d.localPosition);
                final old = _region;
                setState(() {
                  _error = null;
                  if (_moving && old != null) {
                    final delta = p - _origin!;
                    _region = old.shift(
                      Offset(
                        delta.dx.clamp(-old.left, 1.0 - old.right),
                        delta.dy.clamp(-old.top, 1.0 - old.bottom),
                      ),
                    );
                    _origin = p;
                  } else {
                    _region = Rect.fromPoints(_origin!, p);
                  }
                });
              },
        child: Stack(
          fit: StackFit.expand,
          children: [
            RawImage(image: image, fit: BoxFit.fill),
            if (_manual && selection != null)
              Positioned.fromRect(
                rect: _scale(selection, size),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.lightBlueAccent, width: 2),
                    color: Colors.blue.withValues(alpha: .16),
                  ),
                ),
              ),
            if (!_manual)
              for (final a in _amounts)
                Positioned.fromRect(
                  rect: _scale(a.bounds, size).inflate(7),
                  child: Tooltip(
                    message: rupiah(a.amount),
                    child: InkWell(
                      onTap: () => Navigator.pop(context, a.amount),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.amber.withValues(alpha: .18),
                          border: Border.all(color: Colors.amber, width: 2),
                          borderRadius: BorderRadius.circular(7),
                        ),
                      ),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    final region = _region;
    final valid = region != null && region.width > .02 && region.height > .005;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pilih nominal'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, 0),
            child: const Text('Ketik sendiri'),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_busy) const LinearProgressIndicator(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
              child: Text(
                _error ??
                    (_busy
                        ? 'Membaca nominal di perangkat…'
                        : _manual
                        ? 'Tarik kotak mengelilingi nominal. Geser kotak untuk memindahkannya.'
                        : 'Ketuk jumlah yang dibayar atau diterima. Abaikan angka promo.'),
                textAlign: TextAlign.center,
              ),
            ),
            Expanded(
              child: ColoredBox(
                color: const Color(0xff111827),
                child: LayoutBuilder(
                  builder: (context, c) {
                    if (image == null) {
                      return const Center(
                        child: Icon(
                          Icons.receipt_long_rounded,
                          color: Colors.white54,
                        ),
                      );
                    }
                    final scale = math.min(
                      c.maxWidth / image.width,
                      c.maxHeight / image.height,
                    );
                    return Center(
                      child: _preview(
                        image,
                        Size(image.width * scale, image.height * scale),
                      ),
                    );
                  },
                ),
              ),
            ),
            if (!_busy && !_manual)
              SizedBox(
                height: 58,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _amounts.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => Center(
                    child: ActionChip(
                      label: Text(rupiah(_amounts[i].amount)),
                      onPressed: () =>
                          Navigator.pop(context, _amounts[i].amount),
                    ),
                  ),
                ),
              ),
            if (!_busy && image != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Row(
                  children: [
                    if (_manual)
                      IconButton(
                        tooltip: 'Ulangi pemindaian penuh',
                        onPressed: () {
                          _region = null;
                          _manual = false;
                          _scan();
                        },
                        icon: const Icon(Icons.refresh_rounded),
                      ),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: !_manual
                            ? () => setState(() {
                                _manual = true;
                                _region = null;
                              })
                            : valid
                            ? () => _scan(region: region)
                            : null,
                        icon: Icon(
                          _manual
                              ? Icons.document_scanner_outlined
                              : Icons.crop_rounded,
                        ),
                        label: Text(
                          _manual ? 'Baca area' : 'Pilih area manual',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
