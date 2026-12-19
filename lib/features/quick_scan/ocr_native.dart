import 'package:flutter/services.dart';

Future<String> recognize(Uint8List bytes, bool cropped) async =>
    (await const MethodChannel(
      'dompetku/scan',
    ).invokeMethod<String>('recognize', bytes))!;
