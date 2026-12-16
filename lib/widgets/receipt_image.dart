import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Menampilkan gambar bukti tagihan secara aman di Web (data URI / blob URL)
/// maupun di Android/iOS (File lokal).
class ReceiptImage extends StatelessWidget {
  final String source;
  final double? width;
  final double? height;
  final BoxFit fit;

  const ReceiptImage({
    super.key,
    required this.source,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  Widget _broken() => Container(
        width: width ?? 92,
        height: height ?? 92,
        color: Colors.grey.shade300,
        child: const Icon(Icons.broken_image_rounded),
      );

  @override
  Widget build(BuildContext context) {
    if (source.startsWith('data:image')) {
      try {
        final base64Str = source.split(',').last;
        final bytes = base64Decode(base64Str);
        return Image.memory(
          bytes,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, _, _) => _broken(),
        );
      } catch (_) {
        return _broken();
      }
    }
    if (kIsWeb || source.startsWith('http') || source.startsWith('blob:')) {
      return Image.network(
        source,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => _broken(),
      );
    }
    return Image.file(
      File(source),
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, _, _) => _broken(),
    );
  }
}
