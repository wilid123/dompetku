import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/format.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../widgets/receipt_image.dart';
import '../../widgets/ui_kit.dart';
import 'item_list_sheet.dart';
import 'transaction_note_field.dart';

class TxnFormScreen extends StatefulWidget {
  final TxType initialType;
  final Txn? existing;
  final DateTime? initialDate;
  final RecurringBill? fromBill;

  const TxnFormScreen({
    super.key,
    this.initialType = TxType.expense,
    this.existing,
    this.initialDate,
    this.fromBill,
  });

  @override
  State<TxnFormScreen> createState() => _TxnFormScreenState();
}

class _TxnFormScreenState extends State<TxnFormScreen> {
  final _repo = Repository.instance;
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _picker = ImagePicker();

  late TxType _type;
  late DateTime _date;
  List<Category> _categories = [];
  List<PaymentMethod> _methods = [];
  List<String> _noteHistory = [];
  int? _categoryId;
  int? _methodId;
  List<String> _photos = [];
  List<LineItem> _items = [];
  Budget? _categoryBudget;
  bool _saving = false;
  bool _loading = true;

  bool get _isEdit => widget.existing != null;

  static const _quickAmounts = [
    (10000, '+10rb'),
    (25000, '+25rb'),
    (50000, '+50rb'),
    (100000, '+100rb'),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.existing != null) {
      final t = widget.existing!;
      _type = t.type;
      _date = t.date;
      _categoryId = t.categoryId;
      _methodId = t.paymentMethodId;
      _amountCtrl.text = formatNumber(t.amount);
      _noteCtrl.text = t.note;
    } else if (widget.fromBill != null) {
      final b = widget.fromBill!;
      _type = TxType.expense;
      _date = DateTime.now();
      _categoryId = b.categoryId;
      _methodId = b.paymentMethodId ?? AppState.instance.lastPaymentMethodId;
      _amountCtrl.text = formatNumber(b.amount);
      _noteCtrl.text = b.name;
    } else {
      _type = widget.initialType;
      _date = widget.initialDate ?? DateTime.now();
      _methodId = AppState.instance.lastPaymentMethodId;
    }
    _loadData();
  }

  Future<void> _loadData() async {
    final type = _type;
    final cats = await _repo.categories(type: type);
    final methods = await _repo.paymentMethods();
    final notes = await _repo.transactionNotes(type);
    if (!mounted || type != _type) return;
    List<String> photos = _photos;
    if (_isEdit && _loading) {
      final atts = await _repo.attachments(widget.existing!.id!);
      photos = atts.map((a) => a.filePath).toList();
    }
    int? catId = _categoryId;
    if (catId == null || !cats.any((c) => c.id == catId)) {
      final preferred = _type.isIncome ? 'penjualan' : 'belanja';
      final match = cats.where((c) => c.name.toLowerCase() == preferred);
      catId = match.isNotEmpty
          ? match.first.id
          : (cats.isNotEmpty ? cats.first.id : null);
    }
    int? pmId = _methodId;
    if (pmId == null || !methods.any((m) => m.id == pmId)) {
      pmId = methods.isNotEmpty ? methods.first.id : null;
    }
    Budget? budget;
    if (_type == TxType.expense && catId != null) {
      budget = await _repo.budgetForCategory(catId, _date);
    }
    if (!mounted || type != _type) return;
    setState(() {
      _categories = cats;
      _methods = methods;
      _noteHistory = notes;
      _categoryId = catId;
      _methodId = pmId;
      _photos = photos;
      _categoryBudget = budget;
      _loading = false;
    });
  }

  Future<void> _switchType(TxType t) async {
    if (_type == t) return;
    setState(() {
      _type = t;
      _noteHistory = [];
      _categoryId = null;
      _categoryBudget = null;
    });
    await _loadData();
  }

  Future<void> _selectCategory(int id) async {
    setState(() => _categoryId = id);
    if (_type == TxType.expense) {
      final b = await _repo.budgetForCategory(id, _date);
      if (mounted) setState(() => _categoryBudget = b);
    }
  }

  void _addQuickAmount(int delta) {
    final next = parseAmount(_amountCtrl.text) + delta;
    final formatted = formatNumber(next);
    _amountCtrl.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
    HapticFeedback.selectionClick();
    setState(() {});
  }

  void _clearAmount() {
    _amountCtrl.clear();
    setState(() {});
  }

  Future<void> _openCalculator() async {
    final res =
        await showMiniCalculatorSheet(context, parseAmount(_amountCtrl.text));
    if (res == null) return;
    final formatted = res <= 0 ? '' : formatNumber(res);
    _amountCtrl.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
    setState(() {});
  }

  Future<void> _openItemList() async {
    final result = await showItemListSheet(context, initial: _items);
    if (result == null) return;
    setState(() {
      _items = result;
      if (_items.isNotEmpty) {
        final total = _items.fold<int>(0, (s, e) => s + e.subtotal);
        final formatted = formatNumber(total);
        _amountCtrl.value = TextEditingValue(
          text: formatted,
          selection: TextSelection.collapsed(offset: formatted.length),
        );
        _noteCtrl.text = _items.map((e) => e.formatLine()).join('\n');
      }
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2015),
      lastDate: DateTime(2100),
      locale: const Locale('id', 'ID'),
    );
    if (picked == null) return;
    setState(() {
      _date = DateTime(
          picked.year, picked.month, picked.day, _date.hour, _date.minute);
    });
    if (_type == TxType.expense && _categoryId != null) {
      final b = await _repo.budgetForCategory(_categoryId!, _date);
      if (mounted) setState(() => _categoryBudget = b);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_date),
    );
    if (picked == null) return;
    setState(() {
      _date = DateTime(
          _date.year, _date.month, _date.day, picked.hour, picked.minute);
    });
  }

  Future<void> _addPhoto(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        imageQuality: 75,
      );
      if (file == null) return;
      if (kIsWeb) {
        final bytes = await file.readAsBytes();
        final dataUri = 'data:image/jpeg;base64,${base64Encode(bytes)}';
        setState(() => _photos.add(dataUri));
      } else {
        setState(() => _photos.add(file.path));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil foto: $e')),
      );
    }
  }

  Future<void> _save({bool stayForNext = false}) async {
    final amount = parseAmount(_amountCtrl.text);
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan nominal lebih dari Rp 0')),
      );
      return;
    }
    if (_categoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih kategori terlebih dahulu')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final txn = Txn(
        id: widget.existing?.id,
        type: _type,
        amount: amount,
        categoryId: _categoryId!,
        paymentMethodId: _methodId,
        recurringBillId: widget.fromBill?.id ?? widget.existing?.recurringBillId,
        debtId: widget.existing?.debtId,
        date: _date,
        note: _noteCtrl.text.trim(),
        createdAt: widget.existing?.createdAt,
      );
      await _repo.saveTransaction(txn, _photos);
      if (widget.fromBill != null) {
        await _repo.advanceRecurringBill(widget.fromBill!);
      }
      await AppState.instance.setLastPaymentMethod(_methodId);
      HapticFeedback.mediumImpact();
      AppState.instance.dataChanged();
      if (!mounted) return;
      if (stayForNext) {
        setState(() {
          if (txn.type == _type && txn.note.isNotEmpty) {
            final key = txn.note.toLowerCase();
            _noteHistory = [
              txn.note,
              ..._noteHistory.where((note) => note.toLowerCase() != key),
            ];
          }
          _amountCtrl.clear();
          _noteCtrl.clear();
          _photos = [];
          _items = [];
          _date = DateTime.now();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Transaksi tersimpan! Silakan lanjut catat berikutnya.'),
            duration: Duration(seconds: 2),
          ),
        );
      } else {
        Navigator.pop(context, true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final title = _isEdit
        ? 'Edit Transaksi'
        : (_type.isIncome ? 'Catat Pemasukan' : 'Catat Pengeluaran');

    return Scaffold(
      body: SoftBlueHeaderBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: Row(
                  children: [
                    CircleIconButton(
                      icon: Icons.arrow_back_rounded,
                      onTap: () => Navigator.pop(context),
                    ),
                    Expanded(
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 44),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                        children: [
                          // Segmented Pill Toggle Terima / Bayar
                          Center(
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: dark ? AppColors.cardDark : Colors.white,
                                borderRadius: BorderRadius.circular(999),
                                boxShadow: softShadow(context),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _TypePill(
                                    label: 'Terima',
                                    active: _type == TxType.income,
                                    activeColor: AppColors.income,
                                    onTap: () => _switchType(TxType.income),
                                  ),
                                  _TypePill(
                                    label: 'Bayar',
                                    active: _type == TxType.expense,
                                    activeColor: AppColors.primary,
                                    onTap: () => _switchType(TxType.expense),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Input Nominal Besar (tanpa garis kursor "|") + Kalkulator cepat
                          SoftCard(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                            child: Column(
                              children: [
                                Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Text(
                                      'Nominal',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                    ),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: IconButton(
                                        tooltip: 'Kalkulator Cepat',
                                        visualDensity: VisualDensity.compact,
                                        onPressed: _openCalculator,
                                        icon: const Icon(
                                          Icons.calculate_outlined,
                                          size: 21,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    Text(
                                      'Rp ',
                                      style: TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w700,
                                        color: _type.isIncome
                                            ? AppColors.income
                                            : Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant,
                                      ),
                                    ),
                                    Flexible(
                                      child: IntrinsicWidth(
                                        child: TextField(
                                          controller: _amountCtrl,
                                          showCursor: false,
                                          keyboardType: TextInputType.number,
                                          textAlign: TextAlign.center,
                                          autofocus:
                                              !_isEdit && widget.fromBill == null,
                                          inputFormatters: [
                                            ThousandsFormatter()
                                          ],
                                          onChanged: (_) => setState(() {}),
                                          style: TextStyle(
                                            fontSize: 34,
                                            fontWeight: FontWeight.w800,
                                            color: _type.isIncome
                                                ? AppColors.income
                                                : Theme.of(context)
                                                    .colorScheme
                                                    .onSurface,
                                          ),
                                          decoration: const InputDecoration(
                                            filled: false,
                                            hintText: '0',
                                            isDense: true,
                                            border: InputBorder.none,
                                            contentPadding: EdgeInsets.zero,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                // Chip nominal cepat
                                Wrap(
                                  alignment: WrapAlignment.center,
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    ..._quickAmounts.map((q) => ActionChip(
                                          label: Text(q.$2,
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700)),
                                          visualDensity: VisualDensity.compact,
                                          shape: const StadiumBorder(),
                                          backgroundColor: dark
                                              ? Colors.white
                                                  .withValues(alpha: 0.08)
                                              : AppColors.canvasLight,
                                          side: BorderSide.none,
                                          onPressed: () =>
                                              _addQuickAmount(q.$1),
                                        )),
                                    if (parseAmount(_amountCtrl.text) > 0)
                                      ActionChip(
                                        label: const Text('Reset',
                                            style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.expense)),
                                        visualDensity: VisualDensity.compact,
                                        shape: const StadiumBorder(),
                                        backgroundColor: dark
                                            ? AppColors.expense
                                                .withValues(alpha: 0.2)
                                            : AppColors.expensePastel,
                                        side: BorderSide.none,
                                        onPressed: _clearAmount,
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),

                          TransactionNoteField(
                            key: ObjectKey(_noteHistory),
                            controller: _noteCtrl,
                            history: _noteHistory,
                            hintText: _type.isIncome
                                ? 'Catatan pemasukan (mis. Gaji bulanan)'
                                : 'Catatan pengeluaran (mis. Makan siang)',
                          ),
                          const SizedBox(height: 14),

                          // Lampiran Bukti Tagihan & Rincian Barang (sejajar rapi)
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              PastelChip(
                                label: 'Kamera',
                                icon: Icons.camera_alt_rounded,
                                bgColor: AppColors.purplePastel,
                                fgColor: AppColors.purple,
                                onTap: () => _addPhoto(ImageSource.camera),
                              ),
                              PastelChip(
                                label: 'Galeri',
                                icon: Icons.photo_library_rounded,
                                bgColor: AppColors.primarySoft,
                                fgColor: AppColors.primary,
                                onTap: () => _addPhoto(ImageSource.gallery),
                              ),
                              PastelChip(
                                label: _items.isEmpty
                                    ? 'Rincian Barang'
                                    : 'Barang (${_items.length})',
                                icon: Icons.playlist_add_rounded,
                                bgColor: AppColors.incomePastel,
                                fgColor: AppColors.income,
                                onTap: _openItemList,
                              ),
                            ],
                          ),
                          if (_photos.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 92,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: _photos.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 10),
                                itemBuilder: (_, i) {
                                  final fp = _photos[i];
                                  return Stack(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(16),
                                        child: ReceiptImage(
                                          source: fp,
                                          width: 92,
                                          height: 92,
                                        ),
                                      ),
                                      Positioned(
                                        top: 4,
                                        right: 4,
                                        child: GestureDetector(
                                          onTap: () => setState(
                                              () => _photos.removeAt(i)),
                                          child: Container(
                                            padding: const EdgeInsets.all(4),
                                            decoration: const BoxDecoration(
                                              color: Colors.black54,
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(Icons.close,
                                                size: 14, color: Colors.white),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),

                          // Kategori
                          const Text('Kategori',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 14.5)),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _categories.map((c) {
                              final color = Color(c.color);
                              final sel = c.id == _categoryId;
                              return PastelChip(
                                label: c.name,
                                icon: iconFor(c.icon),
                                bgColor:
                                    color.withValues(alpha: dark ? 0.25 : 0.14),
                                fgColor: dark ? Colors.white : color,
                                selected: sel,
                                onTap: () => _selectCategory(c.id!),
                              );
                            }).toList(),
                          ),
                          if (_categoryBudget != null) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: _categoryBudget!.remaining >= 0
                                    ? AppColors.primarySoft
                                    : AppColors.expensePastel,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.pie_chart_outline_rounded,
                                    size: 18,
                                    color: _categoryBudget!.remaining >= 0
                                        ? AppColors.primary
                                        : AppColors.expense,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _categoryBudget!.remaining >= 0
                                          ? 'Sisa anggaran bulan ini: ${rupiah(_categoryBudget!.remaining)}'
                                          : 'Anggaran terlampaui ${rupiah(-_categoryBudget!.remaining)}',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: _categoryBudget!.remaining >= 0
                                            ? AppColors.primary
                                            : AppColors.expense,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),

                          // Metode Pembayaran
                          const Text('Metode Pembayaran',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 14.5)),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _methods.map((m) {
                              final sel = m.id == _methodId;
                              return ChoiceChip(
                                label: Text(m.name),
                                selected: sel,
                                showCheckmark: false,
                                shape: const StadiumBorder(),
                                selectedColor: AppColors.primary,
                                labelStyle: TextStyle(
                                  color: sel
                                      ? Colors.white
                                      : Theme.of(context).colorScheme.onSurface,
                                  fontWeight: FontWeight.w600,
                                ),
                                onSelected: (_) =>
                                    setState(() => _methodId = m.id),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 18),

                          // Tanggal & Waktu
                          Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: SoftCard(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 14),
                                  radius: 18,
                                  onTap: _pickDate,
                                  child: Row(
                                    children: [
                                      const Icon(Icons.calendar_today_rounded,
                                          size: 18, color: AppColors.primary),
                                      const SizedBox(width: 10),
                                      Text(fmtDate(_date),
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600)),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 2,
                                child: SoftCard(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 14),
                                  radius: 18,
                                  onTap: _pickTime,
                                  child: Row(
                                    children: [
                                      const Icon(Icons.access_time_rounded,
                                          size: 18, color: AppColors.primary),
                                      const SizedBox(width: 8),
                                      Text(fmtTime(_date),
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600)),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                        ],
                      ),
              ),
              if (!_loading)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
                  child: (!_isEdit && widget.fromBill == null)
                      ? Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(50),
                                  side: const BorderSide(
                                      color: AppColors.primary),
                                  foregroundColor: AppColors.primary,
                                  textStyle: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700),
                                ),
                                onPressed: _saving
                                    ? null
                                    : () => _save(stayForNext: true),
                                child: const Text('Simpan & Lanjut'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size.fromHeight(50),
                                ),
                                onPressed: _saving ? null : () => _save(),
                                child: _saving
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white),
                                      )
                                    : const Text('Simpan'),
                              ),
                            ),
                          ],
                        )
                      : FilledButton(
                          onPressed: _saving ? null : () => _save(),
                          child: _saving
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white),
                                )
                              : Text(_isEdit ? 'Simpan Perubahan' : 'Simpan'),
                        ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypePill extends StatelessWidget {
  final String label;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  const _TypePill({
    required this.label,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 10),
        decoration: BoxDecoration(
          color: active ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: active
                ? Colors.white
                : Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
