import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme.dart';
import '../../core/format.dart';

class LineItem {
  final String name;
  final double qty;
  final String unit;
  final int price;

  const LineItem({
    required this.name,
    required this.qty,
    required this.unit,
    required this.price,
  });

  int get subtotal => (qty * price).round();

  String get qtyFormatted =>
      qty == qty.roundToDouble() ? qty.toInt().toString() : qty.toString();

  /// Contoh output: `ayam 2 kg @ 40.000 = 80.000`
  String formatLine() {
    final unitPart = unit.trim().isEmpty ? '' : ' ${unit.trim()}';
    return '$name $qtyFormatted$unitPart @ ${formatNumber(price)} = ${formatNumber(subtotal)}';
  }
}

/// Bottom sheet modern untuk menambahkan rincian barang (nama, qty, satuan, harga).
/// Mengembalikan daftar [LineItem] saat pengguna menekan "Terapkan".
Future<List<LineItem>?> showItemListSheet(
  BuildContext context, {
  List<LineItem> initial = const [],
}) {
  return showModalBottomSheet<List<LineItem>>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _ItemListSheetBody(initial: initial),
  );
}

class _ItemListSheetBody extends StatefulWidget {
  final List<LineItem> initial;
  const _ItemListSheetBody({required this.initial});

  @override
  State<_ItemListSheetBody> createState() => _ItemListSheetBodyState();
}

class _ItemListSheetBodyState extends State<_ItemListSheetBody> {
  final _nameCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '1');
  final _unitCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _nameFocus = FocusNode();

  late List<LineItem> _items;

  static const _quickUnits = ['pcs', 'kg', 'gr', 'ltr', 'porsi', 'dus', 'bks'];

  @override
  void initState() {
    super.initState();
    _items = List<LineItem>.from(widget.initial);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _qtyCtrl.dispose();
    _unitCtrl.dispose();
    _priceCtrl.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  int get _total => _items.fold<int>(0, (s, e) => s + e.subtotal);

  void _addItem() {
    final name = _nameCtrl.text.trim();
    final qty =
        double.tryParse(_qtyCtrl.text.trim().replaceAll(',', '.')) ?? 0;
    final price = parseAmount(_priceCtrl.text);
    if (name.isEmpty || qty <= 0 || price <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Isi nama barang, kuantitas, dan harga terlebih dahulu')),
      );
      return;
    }
    setState(() {
      _items.add(LineItem(
        name: name,
        qty: qty,
        unit: _unitCtrl.text.trim(),
        price: price,
      ));
      _nameCtrl.clear();
      _qtyCtrl.text = '1';
      _unitCtrl.clear();
      _priceCtrl.clear();
    });
    HapticFeedback.selectionClick();
    _nameFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = dark ? AppColors.cardDark : Colors.white;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(18, 2, 18, bottomInset + 18),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.84,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Rincian Barang',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ),
                Text(
                  'Total ${rupiah(_total)}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Form input barang
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(22),
                boxShadow: softShadow(context),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _nameCtrl,
                    focusNode: _nameFocus,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'Nama Barang',
                      hintText: 'Mis. Ayam, Beras, Kopi',
                      filled: true,
                      fillColor: dark
                          ? Colors.white.withValues(alpha: 0.05)
                          : AppColors.canvasLight,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: _qtyCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: 'Qty',
                            filled: true,
                            fillColor: dark
                                ? Colors.white.withValues(alpha: 0.05)
                                : AppColors.canvasLight,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: _unitCtrl,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: 'Satuan',
                            hintText: 'kg/pcs',
                            filled: true,
                            fillColor: dark
                                ? Colors.white.withValues(alpha: 0.05)
                                : AppColors.canvasLight,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: _priceCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [ThousandsFormatter()],
                          onSubmitted: (_) => _addItem(),
                          decoration: InputDecoration(
                            labelText: 'Harga',
                            prefixText: 'Rp ',
                            filled: true,
                            fillColor: dark
                                ? Colors.white.withValues(alpha: 0.05)
                                : AppColors.canvasLight,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Chip satuan cepat
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _quickUnits.map((u) {
                        final active = _unitCtrl.text.trim() == u;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(u,
                                style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600)),
                            selected: active,
                            showCheckmark: false,
                            visualDensity: VisualDensity.compact,
                            shape: const StadiumBorder(),
                            onSelected: (_) =>
                                setState(() => _unitCtrl.text = u),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                      ),
                      onPressed: _addItem,
                      icon: const Icon(Icons.add_rounded, size: 19),
                      label: const Text('Tambahkan'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Daftar barang yang sudah ditambahkan
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Daftar Barang (${_items.length})',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
                if (_items.isNotEmpty)
                  TextButton(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      foregroundColor: AppColors.expense,
                    ),
                    onPressed: () => setState(() => _items.clear()),
                    child: const Text('Hapus Semua'),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Flexible(
              child: Container(
                constraints: const BoxConstraints(minHeight: 86, maxHeight: 220),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: _items.isEmpty
                    ? Center(
                        child: Text(
                          'Belum ada barang ditambahkan',
                          style: TextStyle(
                            fontSize: 12.5,
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        itemCount: _items.length,
                        separatorBuilder: (_, _) => Divider(
                          height: 1,
                          color: Theme.of(context)
                              .dividerColor
                              .withValues(alpha: 0.14),
                        ),
                        itemBuilder: (_, i) {
                          final it = _items[i];
                          return ListTile(
                            dense: true,
                            contentPadding:
                                const EdgeInsets.only(left: 14, right: 6),
                            title: Text(
                              it.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 13.5),
                            ),
                            subtitle: Text(
                              '${it.qtyFormatted}${it.unit.isEmpty ? '' : ' ${it.unit}'} × ${rupiah(it.price)}',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  rupiah(it.subtotal),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                    color: AppColors.primary,
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(Icons.close_rounded,
                                      size: 18),
                                  onPressed: () =>
                                      setState(() => _items.removeAt(i)),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ),
            const SizedBox(height: 14),

            // Tombol Batal & Terapkan
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () => Navigator.pop(context, _items),
                    child: Text(_items.isEmpty
                        ? 'OK'
                        : 'Terapkan (${rupiah(_total)})'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Kalkulator mini untuk menghitung nominal transaksi secara cepat.
Future<int?> showMiniCalculatorSheet(BuildContext context, int initial) {
  return showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _MiniCalculatorBody(initial: initial),
  );
}

class _MiniCalculatorBody extends StatefulWidget {
  final int initial;
  const _MiniCalculatorBody({required this.initial});

  @override
  State<_MiniCalculatorBody> createState() => _MiniCalculatorBodyState();
}

class _MiniCalculatorBodyState extends State<_MiniCalculatorBody> {
  String _display = '0';
  double? _left;
  String? _op;
  bool _freshInput = true;

  @override
  void initState() {
    super.initState();
    if (widget.initial > 0) {
      _display = widget.initial.toString();
    }
  }

  double get _currentVal => double.tryParse(_display) ?? 0;

  void _pressDigit(String d) {
    setState(() {
      if (_freshInput || _display == '0') {
        _display = d == '000' ? '0' : d;
        _freshInput = false;
      } else if (_display.length < 12) {
        _display += d;
      }
    });
  }

  void _pressOp(String op) {
    setState(() {
      if (_left != null && _op != null && !_freshInput) {
        _compute();
      }
      _left = _currentVal;
      _op = op;
      _freshInput = true;
    });
  }

  void _compute() {
    if (_left == null || _op == null) return;
    final r = _currentVal;
    double res = _left!;
    switch (_op) {
      case '+':
        res = _left! + r;
        break;
      case '-':
        res = _left! - r;
        break;
      case '×':
        res = _left! * r;
        break;
      case '÷':
        res = r == 0 ? 0 : _left! / r;
        break;
    }
    final rounded = res.round().clamp(0, 999999999999);
    _display = rounded.toString();
    _left = null;
    _op = null;
    _freshInput = true;
  }

  void _backspace() {
    setState(() {
      if (_display.length <= 1) {
        _display = '0';
      } else {
        _display = _display.substring(0, _display.length - 1);
      }
    });
  }

  void _clear() {
    setState(() {
      _display = '0';
      _left = null;
      _op = null;
      _freshInput = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final formatted = formatNumber(_currentVal.round());
    final expr = _left != null && _op != null
        ? '${formatNumber(_left!.round())} $_op'
        : '';

    Widget keyBtn(String label,
        {Color? bg, Color? fg, VoidCallback? onTap}) {
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Material(
            color: bg ?? (dark ? AppColors.cardDark : Colors.white),
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                height: 50,
                alignment: Alignment.center,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: dark ? AppColors.cardDark : Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (expr.isNotEmpty)
                    Text(expr,
                        style: TextStyle(
                          fontSize: 13,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        )),
                  Text(
                    'Rp $formatted',
                    style: const TextStyle(
                        fontSize: 28, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(children: [
              keyBtn('C',
                  bg: AppColors.expensePastel,
                  fg: AppColors.expense,
                  onTap: _clear),
              keyBtn('⌫',
                  bg: AppColors.primarySoft,
                  fg: AppColors.primary,
                  onTap: _backspace),
              keyBtn('÷',
                  bg: AppColors.primarySoft,
                  fg: AppColors.primary,
                  onTap: () => _pressOp('÷')),
              keyBtn('×',
                  bg: AppColors.primarySoft,
                  fg: AppColors.primary,
                  onTap: () => _pressOp('×')),
            ]),
            Row(children: [
              keyBtn('7', onTap: () => _pressDigit('7')),
              keyBtn('8', onTap: () => _pressDigit('8')),
              keyBtn('9', onTap: () => _pressDigit('9')),
              keyBtn('-',
                  bg: AppColors.primarySoft,
                  fg: AppColors.primary,
                  onTap: () => _pressOp('-')),
            ]),
            Row(children: [
              keyBtn('4', onTap: () => _pressDigit('4')),
              keyBtn('5', onTap: () => _pressDigit('5')),
              keyBtn('6', onTap: () => _pressDigit('6')),
              keyBtn('+',
                  bg: AppColors.primarySoft,
                  fg: AppColors.primary,
                  onTap: () => _pressOp('+')),
            ]),
            Row(children: [
              keyBtn('1', onTap: () => _pressDigit('1')),
              keyBtn('2', onTap: () => _pressDigit('2')),
              keyBtn('3', onTap: () => _pressDigit('3')),
              keyBtn('=',
                  bg: AppColors.primary,
                  fg: Colors.white,
                  onTap: () => setState(_compute)),
            ]),
            Row(children: [
              keyBtn('0', onTap: () => _pressDigit('0')),
              keyBtn('000', onTap: () => _pressDigit('000')),
              Expanded(
                flex: 2,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                    ),
                    onPressed: () {
                      _compute();
                      Navigator.pop(context, _currentVal.round());
                    },
                    child: const Text('Pakai Hasil'),
                  ),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}
