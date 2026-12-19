import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/app_state.dart';
import '../../core/format.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../transaction/transaction_note_field.dart';

class QuickEntry extends StatefulWidget {
  const QuickEntry({
    super.key,
    required this.amount,
    this.compact = false,
    this.receipt,
    this.type = TxType.expense,
  });
  final int amount;
  final bool compact;
  final Uint8List? receipt;
  final TxType type;

  @override
  State<QuickEntry> createState() => _QuickEntryState();
}

class _QuickEntryState extends State<QuickEntry> {
  final _repo = Repository.instance;
  late final _amount = TextEditingController(
    text: widget.amount > 0 ? formatNumber(widget.amount) : '',
  );
  final _note = TextEditingController();
  late TxType _type = widget.type;
  DateTime _date = DateTime.now();
  List<Category> _categories = [];
  List<PaymentMethod> _methods = [];
  List<String> _history = [];
  Category? _category;
  PaymentMethod? _method;
  bool _loading = true;
  bool _saving = false;
  bool _attach = false;
  bool _details = false;
  bool _manualCategory = false;
  String? _error;
  bool _haptic = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final type = _type;
    try {
      final categories = await _repo.categories(type: type);
      final history = await _repo.transactionNotes(type);
      if (_methods.isEmpty) {
        final prefs = await SharedPreferences.getInstance();
        final methods = await _repo.paymentMethods(onlyActive: false);
        if (!mounted || type != _type) return;
        _attach =
            widget.receipt != null && (prefs.getBool('scan.attach') ?? false);
        _haptic = prefs.getBool('scan.haptic') ?? true;
        _methods = [
          for (final name in ['GoPay', 'ShopeePay'])
            if (!methods.any((m) => m.name.toLowerCase() == name.toLowerCase()))
              PaymentMethod(name: name, icon: 'ewallet'),
          ...methods.where((m) => m.isActive),
        ];
        if (widget.compact) {
          _method =
              _methods
                  .where((m) => m.name.toLowerCase() == 'e-wallet')
                  .firstOrNull ??
              const PaymentMethod(name: 'E-Wallet', icon: 'ewallet');
          if (!_methods.contains(_method)) _methods.add(_method!);
        } else {
          _method =
              _methods
                  .where(
                    (m) =>
                        m.id != null &&
                        m.id == AppState.instance.lastPaymentMethodId &&
                        (widget.receipt == null || m.icon == 'ewallet'),
                  )
                  .firstOrNull ??
              _methods
                  .where((m) => m.icon == 'ewallet' && m.id != null)
                  .firstOrNull ??
              _methods.firstOrNull;
        }
      }
      if (!mounted || type != _type) return;
      setState(() {
        _categories = categories;
        _history = history;
        _category =
            categories.where((c) => c.name == 'Lainnya').firstOrNull ??
            categories.firstOrNull;
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Data tidak dapat dimuat. Tutup dan coba lagi.';
        });
      }
    }
  }

  Future<void> _suggest(String note) async {
    if (_manualCategory) return;
    final type = _type;
    final recent = await _repo.transactions(
      type: type,
      search: note,
      limit: 30,
    );
    final match = recent
        .where((t) => t.note.toLowerCase() == note.toLowerCase())
        .firstOrNull;
    final category = _categories
        .where((c) => c.id == match?.categoryId)
        .firstOrNull;
    if (mounted &&
        !_manualCategory &&
        !_saving &&
        _type == type &&
        _note.text == note &&
        category != null) {
      setState(() => _category = category);
    }
  }

  Future<void> _save() async {
    final value = parseAmount(_amount.text);
    final category = _category;
    if (_saving || _loading) return;
    if (value <= 0 || category == null) {
      setState(
        () => _error = value <= 0
            ? 'Masukkan nominal lebih dari Rp 0.'
            : 'Tambahkan kategori terlebih dahulu.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final payment = _method;
      if (payment != null && payment.id == null) {
        final id = await _repo.savePaymentMethod(payment);
        final stored = PaymentMethod(
          id: id,
          name: payment.name,
          icon: payment.icon,
        );
        _methods[_methods.indexOf(payment)] = stored;
        _method = stored;
      }
      final txn = Txn(
        type: _type,
        amount: value,
        categoryId: category.id!,
        paymentMethodId: _method?.id,
        date: _date,
        note: _note.text.trim(),
      );
      final id = await _repo.saveScan(txn, _attach ? widget.receipt : null);
      AppState.instance.dataChanged();
      if (_haptic) HapticFeedback.mediumImpact();
      if (mounted) Navigator.pop(context, id);
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = _attach
              ? 'Gagal menyimpan. Coba tanpa lampiran.'
              : 'Gagal menyimpan transaksi. Periksa ruang penyimpanan.';
          _saving = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return PopScope(
      canPop: !_saving,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            8,
            20,
            MediaQuery.viewInsetsOf(context).bottom + 18,
          ),
          child: AbsorbPointer(
            absorbing: _saving,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      'Catat cepat',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Tutup',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                TextField(
                  controller: _amount,
                  keyboardType: TextInputType.number,
                  inputFormatters: [ThousandsFormatter()],
                  autofocus: widget.amount == 0,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                  decoration: const InputDecoration(
                    prefixText: 'Rp ',
                    hintText: '0',
                    suffixIcon: Icon(Icons.edit_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                SegmentedButton<TxType>(
                  segments: const [
                    ButtonSegment(
                      value: TxType.income,
                      label: Text('Terima'),
                      icon: Icon(Icons.south_west),
                    ),
                    ButtonSegment(
                      value: TxType.expense,
                      label: Text('Bayar'),
                      icon: Icon(Icons.north_east),
                    ),
                  ],
                  selected: {_type},
                  onSelectionChanged: (set) {
                    if (_type == set.first) return;
                    setState(() {
                      _type = set.first;
                      _category = null;
                      _manualCategory = false;
                      _loading = true;
                      _error = null;
                    });
                    _load();
                  },
                ),
                const SizedBox(height: 12),
                if (_loading)
                  const LinearProgressIndicator()
                else ...[
                  TransactionNoteField(
                    key: ValueKey(_type),
                    controller: _note,
                    history: _history,
                    onSelected: _suggest,
                    hintText: _type.isIncome
                        ? 'Catatan pemasukan'
                        : 'Apa yang kamu beli?',
                  ),
                  if (widget.compact)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: [
                          Icon(Icons.account_balance_wallet_outlined, size: 18),
                          SizedBox(width: 8),
                          Text('E-Wallet'),
                        ],
                      ),
                    )
                  else
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Rincian lainnya'),
                      subtitle: Text(
                        [
                          _category?.name,
                          _method?.name,
                          if (_attach) 'Ada lampiran',
                        ].whereType<String>().join(' · '),
                      ),
                      trailing: Icon(
                        _details ? Icons.expand_less : Icons.expand_more,
                      ),
                      onTap: () => setState(() => _details = !_details),
                    ),
                  if (_details) ...[
                    DropdownButtonFormField<Category>(
                      initialValue: _category,
                      key: ValueKey(_category),
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Kategori'),
                      items: [
                        for (final c in _categories)
                          DropdownMenuItem(value: c, child: Text(c.name)),
                      ],
                      onChanged: (c) => setState(() {
                        _manualCategory = true;
                        _category = c;
                      }),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<PaymentMethod>(
                      initialValue: _method,
                      key: ValueKey(_method),
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Metode pembayaran',
                      ),
                      items: [
                        for (final m in _methods)
                          DropdownMenuItem(value: m, child: Text(m.name)),
                      ],
                      onChanged: (m) => setState(() => _method = m),
                    ),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        TextButton.icon(
                          icon: const Icon(Icons.event_outlined),
                          label: Text(fmtDate(_date)),
                          onPressed: () async {
                            final day = await showDatePicker(
                              context: context,
                              initialDate: _date,
                              firstDate: DateTime(2015),
                              lastDate: DateTime(2100),
                            );
                            if (day != null && mounted) {
                              setState(
                                () => _date = DateTime(
                                  day.year,
                                  day.month,
                                  day.day,
                                  _date.hour,
                                  _date.minute,
                                ),
                              );
                            }
                          },
                        ),
                        TextButton.icon(
                          icon: const Icon(Icons.schedule),
                          label: Text(fmtTime(_date)),
                          onPressed: () async {
                            final time = await showTimePicker(
                              context: context,
                              initialTime: TimeOfDay.fromDateTime(_date),
                            );
                            if (time != null && mounted) {
                              setState(
                                () => _date = DateTime(
                                  _date.year,
                                  _date.month,
                                  _date.day,
                                  time.hour,
                                  time.minute,
                                ),
                              );
                            }
                          },
                        ),
                      ],
                    ),
                    if (widget.receipt != null)
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Lampirkan gambar lengkap'),
                        value: _attach,
                        onChanged: (v) => setState(() => _attach = v),
                      ),
                  ],
                ],
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(_error!, style: TextStyle(color: colors.error)),
                  ),
                FilledButton(
                  onPressed: _saving || _loading ? null : _save,
                  child: Text(_saving ? 'Menyimpan…' : 'Simpan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
