import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/app_state.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import 'quick_entry.dart';
import 'scan_bridge.dart';
import 'scan_page.dart';

Future<void> startQuickScan(
  BuildContext context, {
  Uint8List? capture,
  TxType? manual,
  bool external = false,
}) async {
  try {
    int amount = 0;
    if (manual == null) {
      if (capture == null) {
        final file = await ImagePicker().pickImage(
          source: ImageSource.gallery,
          maxWidth: 1800,
          maxHeight: 2400,
          imageQuality: 92,
        );
        if (file == null) return;
        capture = await file.readAsBytes();
      }
      final prefs = await SharedPreferences.getInstance();
      if (!context.mounted) return;
      final bytes = capture;
      final selected = await Navigator.push<int>(
        context,
        MaterialPageRoute(
          builder: (_) => ScanPage(
            bytes: bytes,
            manualFirst: prefs.getBool('scan.manual') ?? false,
          ),
        ),
      );
      if (selected == null) return;
      amount = selected;
    }
    if (!context.mounted) return;
    final id = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      enableDrag: false,
      builder: (_) => QuickEntry(
        amount: amount,
        receipt: capture,
        type: manual ?? TxType.expense,
      ),
    );
    if (id == null || !context.mounted) return;
    if (external) {
      await scanChannel.invokeMethod<void>('saved');
    } else {
      final messenger = ScaffoldMessenger.of(context);
      messenger.showSnackBar(
        SnackBar(
          content: const Text('Transaksi tersimpan'),
          action: SnackBarAction(
            label: 'Urungkan',
            onPressed: () async {
              await Repository.instance.deleteTransaction(id);
              AppState.instance.dataChanged();
            },
          ),
        ),
      );
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gambar tidak bisa dibuka. Coba lagi.')),
      );
    }
  } finally {
    if (external) await scanChannel.invokeMethod<void>('return');
  }
}

/// Takes a single in-memory result only when Android brings Dompetku forward.
class QuickScanHost extends StatefulWidget {
  const QuickScanHost({super.key, required this.child});
  final Widget child;
  @override
  State<QuickScanHost> createState() => _QuickScanHostState();
}

class _QuickScanHostState extends State<QuickScanHost>
    with WidgetsBindingObserver {
  bool _busy = false;
  @override
  void initState() {
    super.initState();
    if (isAndroidScan) {
      WidgetsBinding.instance.addObserver(this);
      WidgetsBinding.instance.addPostFrameCallback((_) => _take());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _take();
  }

  Future<void> _take() async {
    if (!mounted || _busy) return;
    _busy = true;
    try {
      final data = await scanChannel.invokeMapMethod<String, dynamic>('take');
      if (!mounted || data == null) return;
      final capture = data['image'] as Uint8List?;
      final action = data['action'];
      if (action == 'scan' && capture == null) return;
      await startQuickScan(
        context,
        capture: capture,
        manual: action == 'scan' ? null : TxTypeX.parse(action),
        external: true,
      );
    } finally {
      _busy = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
