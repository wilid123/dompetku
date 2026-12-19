import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../widgets/ui_kit.dart';
import 'scan_bridge.dart';
import 'quick_scan.dart';

class ScanSettings extends StatefulWidget {
  const ScanSettings({super.key});
  @override
  State<ScanSettings> createState() => _ScanSettingsState();
}

class _ScanSettingsState extends State<ScanSettings>
    with WidgetsBindingObserver {
  SharedPreferences? _prefs;
  bool _enabled = false,
      _allowed = false,
      _snap = true,
      _manual = false,
      _attach = false,
      _haptic = true;
  double _size = 48, _opacity = .6;
  bool _pending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final prefs = await SharedPreferences.getInstance();
    final status = isAndroidScan
        ? await scanChannel.invokeMapMethod<String, dynamic>('status')
        : null;
    if (!mounted) return;
    setState(() {
      _prefs = prefs;
      _attach = prefs.getBool('scan.attach') ?? false;
      _manual = prefs.getBool('scan.manual') ?? false;
      _haptic = prefs.getBool('scan.haptic') ?? true;
      _allowed = status?['allowed'] == true;
      _enabled = status?['enabled'] == true && _allowed;
      _snap = status?['snap'] ?? true;
      _size = (status?['size'] as num?)?.toDouble() ?? 48;
      _opacity = (status?['opacity'] as num?)?.toDouble() ?? .6;
    });
    if (_pending) {
      _pending = false;
      if (_allowed) await _toggle(true);
    }
  }

  Future<void> _diagnose() async {
    final state = await scanChannel.invokeMapMethod<String, dynamic>('status');
    final report = [
      'Dompetku Quick Scan',
      'Android API ${state?['api']}',
      'Izin tombol: ${state?['allowed']}',
      'Layanan tombol: ${state?['enabled']}',
      'Tangkapan terakhir: ${state?['capture']}',
      'OCR terakhir: ${state?['ocr']}',
      'Pilih area dahulu: $_manual',
    ].join('\n');
    await Clipboard.setData(ClipboardData(text: report));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Status disalin tanpa data transaksi.')),
      );
    }
  }

  Future<void> _toggle(bool value) async {
    try {
      if (value && !_allowed) {
        _pending = true;
        await scanChannel.invokeMethod<void>('permission');
        return;
      }
      await scanChannel.invokeMethod<void>('configure', {
        'enabled': value,
        'size': _size.round(),
        'opacity': _opacity,
        'snap': _snap,
      });
      if (mounted) {
        setState(() {
          _enabled = value;
          _error = null;
        });
      }
    } catch (_) {
      _pending = false;
      if (mounted) {
        setState(
          () => _error =
              'Tombol tidak dapat diaktifkan. Periksa izin tampil di atas aplikasi lain.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Quick Scan')),
    body: _prefs == null
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.all(18),
            children: [
              SoftCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pindai bukti pembayaran',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Pilih gambar, ketuk nominal atau tandai areanya. Periksa jumlah sebelum menyimpan. Gambar diproses di perangkat.',
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: () => startQuickScan(context),
                      icon: const Icon(Icons.document_scanner_outlined),
                      label: const Text('Pilih gambar'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SoftCard(
                child: Column(
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Pilih area terlebih dahulu'),
                      subtitle: const Text(
                        'Baca hanya bagian gambar yang kamu tandai.',
                      ),
                      value: _manual,
                      onChanged: (v) {
                        setState(() => _manual = v);
                        _prefs!.setBool('scan.manual', v);
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Lampirkan gambar lengkap'),
                      subtitle: const Text(
                        'Bisa diubah untuk setiap transaksi di Rincian lainnya.',
                      ),
                      value: _attach,
                      onChanged: (v) {
                        setState(() => _attach = v);
                        _prefs!.setBool('scan.attach', v);
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Getar saat disimpan'),
                      value: _haptic,
                      onChanged: (v) {
                        setState(() => _haptic = v);
                        _prefs!.setBool('scan.haptic', v);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SoftCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!isAndroidScan)
                      const Text(
                        'Tombol melayang tersedia di aplikasi Android. Di Chrome, pilih gambar dari perangkat.',
                      )
                    else ...[
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Tombol melayang'),
                        subtitle: const Text(
                          'Tampil di luar Dompetku. Android akan meminta izin sebelum mengambil satu gambar layar.',
                        ),
                        value: _enabled,
                        onChanged: _toggle,
                      ),
                      if (_error != null)
                        Text(
                          _error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      const Divider(),
                      Text('Ukuran tombol · ${_size.round()} dp'),
                      Slider(
                        value: _size,
                        min: 40,
                        max: 72,
                        divisions: 8,
                        onChanged: (v) => setState(() => _size = v),
                        onChangeEnd: (_) => _toggle(_enabled),
                      ),
                      Text('Opasitas saat diam · ${(_opacity * 100).round()}%'),
                      Slider(
                        value: _opacity,
                        min: .3,
                        max: 1,
                        divisions: 7,
                        onChanged: (v) => setState(() => _opacity = v),
                        onChangeEnd: (_) => _toggle(_enabled),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Tempelkan ke tepi layar'),
                        value: _snap,
                        onChanged: (v) {
                          setState(() => _snap = v);
                          _toggle(_enabled);
                        },
                      ),
                      const Text(
                        'Ketuk untuk memindai. Tahan untuk menu cepat. Tarik ke tanda silang untuk mematikan. Kamu juga bisa menambahkan Quick Scan di panel setelan cepat Android.',
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _allowed
                            ? 'Izin tampil di atas aplikasi lain diberikan.'
                            : 'Izin tampil di atas aplikasi lain belum diberikan.',
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Beberapa aplikasi dapat memblokir tombol atau tangkapan layar. Gunakan gambar bukti yang diizinkan atau catat manual.',
                      ),
                      TextButton.icon(
                        onPressed: _diagnose,
                        icon: const Icon(Icons.copy_rounded),
                        label: const Text('Salin status diagnostik'),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
  );
}
