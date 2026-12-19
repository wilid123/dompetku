import 'dart:js_interop';
import 'dart:typed_data';

@JS('dompetkuScan')
external JSPromise<JSString> _scan(JSUint8Array bytes, JSBoolean cropped);

Future<String> recognize(Uint8List bytes, bool cropped) async =>
    (await _scan(bytes.toJS, cropped.toJS).toDart).toDart;
