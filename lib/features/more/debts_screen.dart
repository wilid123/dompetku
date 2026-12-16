import 'package:flutter/material.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/format.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../widgets/ui_kit.dart';

class DebtsScreen extends StatefulWidget {
  const DebtsScreen({super.key});

  @override
  State<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends State<DebtsScreen> {
  final _repo = Repository.instance;
  DebtKind _tab = DebtKind.hutang;
  List<Debt> _all = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await _repo.debts();
    if (!mounted) return;
    setState(() {
      _all = list;
      _loading = false;
    });
  }

  Future<void> _addDebt() async {
    final methods = await _repo.paymentMethods();
    if (!mounted) return;

    DebtKind kind = _tab;
    final personCtrl = TextEditingController();
    final amtCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    DateTime? dueDate = DateTime.now().add(const Duration(days: 14));
    bool recordToBalance = true;
    int? pmId = methods.isNotEmpty ? methods.first.id : null;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(
              20, 4, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Catat Hutang / Piutang',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                SegmentedButton<DebtKind>(
                  segments: const [
                    ButtonSegment(value: DebtKind.hutang, label: Text('Hutang')),
                    ButtonSegment(
                        value: DebtKind.piutang, label: Text('Piutang')),
                  ],
                  selected: {kind},
                  onSelectionChanged: (s) => setModal(() => kind = s.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: personCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Nama Orang'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amtCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [ThousandsFormatter()],
                  decoration: const InputDecoration(
                      labelText: 'Jumlah', prefixText: 'Rp '),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Catatan (opsional)'),
                ),
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Jatuh Tempo'),
                  trailing: TextButton(
                    onPressed: () async {
                      final p = await showDatePicker(
                        context: ctx,
                        initialDate: dueDate ?? DateTime.now(),
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                        locale: const Locale('id', 'ID'),
                      );
                      if (p != null) setModal(() => dueDate = p);
                    },
                    child: Text(dueDate == null ? 'Pilih' : fmtDate(dueDate!)),
                  ),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Catat ke saldo'),
                  subtitle: Text(
                    kind == DebtKind.hutang
                        ? 'Menambah saldo sebagai Pinjaman Diterima'
                        : 'Mengurangi saldo sebagai Memberi Pinjaman',
                    style: const TextStyle(fontSize: 12),
                  ),
                  value: recordToBalance,
                  onChanged: (v) => setModal(() => recordToBalance = v),
                ),
                if (recordToBalance && methods.isNotEmpty)
                  DropdownButtonFormField<int>(
                    initialValue: pmId,
                    decoration: const InputDecoration(labelText: 'Metode'),
                    items: methods
                        .map((m) =>
                            DropdownMenuItem(value: m.id, child: Text(m.name)))
                        .toList(),
                    onChanged: (v) => setModal(() => pmId = v),
                  ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    final amt = parseAmount(amtCtrl.text);
                    if (personCtrl.text.trim().isEmpty || amt <= 0) return;
                    await _repo.createDebt(
                      Debt(
                        kind: kind,
                        person: personCtrl.text.trim(),
                        amount: amt,
                        date: DateTime.now(),
                        dueDate: dueDate,
                        note: noteCtrl.text.trim(),
                      ),
                      recordToBalance: recordToBalance,
                      paymentMethodId: pmId,
                    );
                    AppState.instance.dataChanged();
                    if (ctx.mounted) Navigator.pop(ctx);
                    _load();
                  },
                  child: const Text('Simpan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _recordPayment(Debt d) async {
    final amtCtrl = TextEditingController(text: formatNumber(d.remaining));
    final methods = await _repo.paymentMethods();
    if (!mounted) return;
    int? pmId = methods.isNotEmpty ? methods.first.id : null;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(d.kind == DebtKind.hutang
              ? 'Bayar Hutang ke ${d.person}'
              : 'Terima Cicilan dari ${d.person}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: amtCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [ThousandsFormatter()],
                decoration: InputDecoration(
                  labelText: 'Nominal (Sisa ${rupiah(d.remaining)})',
                  prefixText: 'Rp ',
                ),
              ),
              if (methods.isNotEmpty) ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  initialValue: pmId,
                  decoration: const InputDecoration(labelText: 'Metode'),
                  items: methods
                      .map((m) =>
                          DropdownMenuItem(value: m.id, child: Text(m.name)))
                      .toList(),
                  onChanged: (v) => setDlg(() => pmId = v),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal')),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(96, 42)),
              onPressed: () async {
                final amt = parseAmount(amtCtrl.text);
                if (amt <= 0) return;
                await _repo.recordDebtPayment(d, amt, paymentMethodId: pmId);
                AppState.instance.dataChanged();
                if (ctx.mounted) Navigator.pop(ctx);
                _load();
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final openHutang = _all
        .where((d) => d.kind == DebtKind.hutang && !d.isPaid)
        .fold<int>(0, (s, d) => s + d.remaining);
    final openPiutang = _all
        .where((d) => d.kind == DebtKind.piutang && !d.isPaid)
        .fold<int>(0, (s, d) => s + d.remaining);
    final filtered = _all.where((d) => d.kind == _tab).toList();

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
                    const Expanded(
                      child: Text(
                        'Hutang & Piutang',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                    ),
                    CircleIconButton(
                      icon: Icons.add_rounded,
                      onTap: _addDebt,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: SoftCard(
                            color: dark
                                ? AppColors.expense.withValues(alpha: 0.2)
                                : AppColors.expensePastel,
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Hutang Saya',
                                    style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.expense)),
                                const SizedBox(height: 4),
                                Text(rupiah(openHutang),
                                    style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.expense)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SoftCard(
                            color: dark
                                ? AppColors.income.withValues(alpha: 0.2)
                                : AppColors.incomePastel,
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Piutang',
                                    style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.income)),
                                const SizedBox(height: 4),
                                Text(rupiah(openPiutang),
                                    style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.income)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SegmentedButton<DebtKind>(
                      segments: const [
                        ButtonSegment(
                            value: DebtKind.hutang, label: Text('Hutang')),
                        ButtonSegment(
                            value: DebtKind.piutang, label: Text('Piutang')),
                      ],
                      selected: {_tab},
                      onSelectionChanged: (s) => setState(() => _tab = s.first),
                    ),
                    const SizedBox(height: 14),
                    if (_loading)
                      const Center(child: CircularProgressIndicator())
                    else if (filtered.isEmpty)
                      SoftCard(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Text('Belum ada catatan ${_tab.label.toLowerCase()}'),
                        ),
                      )
                    else
                      ...filtered.map((d) {
                        final pct = (d.progress * 100).round();
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: SoftCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(d.person,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 15.5)),
                                          Text(
                                            d.isPaid
                                                ? 'Lunas (${rupiah(d.amount)})'
                                                : 'Sisa ${rupiah(d.remaining)} dari ${rupiah(d.amount)}',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (!d.isPaid)
                                      FilledButton(
                                        style: FilledButton.styleFrom(
                                          minimumSize: const Size(0, 36),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 14),
                                          textStyle: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700),
                                        ),
                                        onPressed: () => _recordPayment(d),
                                        child: Text(d.kind == DebtKind.hutang
                                            ? 'Catat Bayar'
                                            : 'Terima'),
                                      )
                                    else
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: AppColors.incomePastel,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: const Text('Lunas',
                                            style: TextStyle(
                                                color: AppColors.income,
                                                fontWeight: FontWeight.w700,
                                                fontSize: 12)),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: d.progress,
                                    minHeight: 7,
                                    backgroundColor:
                                        AppColors.primary.withValues(alpha: 0.14),
                                    color: d.isPaid
                                        ? AppColors.income
                                        : AppColors.primary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('$pct% terbayar',
                                        style: const TextStyle(fontSize: 11.5)),
                                    if (d.dueDate != null)
                                      Text('Jatuh tempo ${fmtDate(d.dueDate!)}',
                                          style:
                                              const TextStyle(fontSize: 11.5)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
