import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const scanChannel = MethodChannel('dompetku/scan');
bool get isAndroidScan =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
bool get supportsScan => kIsWeb || isAndroidScan;
