import 'dart:typed_data';

import 'file_saver_stub.dart' if (dart.library.js_interop) 'file_saver_web.dart'
    as impl;

Future<void> saveOrShareBytes({
  required Uint8List bytes,
  required String filename,
  required String mimeType,
  required String subject,
}) =>
    impl.saveOrShareBytes(
      bytes: bytes,
      filename: filename,
      mimeType: mimeType,
      subject: subject,
    );
