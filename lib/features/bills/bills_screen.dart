import 'package:flutter/material.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/format.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../widgets/ui_kit.dart';
import '../transaction/txn_form_screen.dart';

class BillsScreen extends StatefulWidget {
  const BillsScreen({super.key});

  @override
  State<BillsScreen> createState() => _BillsScreenState();
}

class _BillsScreenState extends State<BillsScreen> {
  final _repo = Repository.instance;
  List<RecurringBill> _bills = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    AppState.instance.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    AppState.instance.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final list = await _repo.recurringBills();
    if (!mounted) return;
    setState(() {
      _bills = list;
      _loading = false;
    });
  }

  Future<void> _markPaid(RecurringBill bill) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TxnFormScreen(fromBill: bill)),
    );
  }

  Future<void> _openEditor([RecurringBill? existing]) async {
    final cats = await _repo.categories(type: TxType.expense);
    final methods = await _repo.paymentMethods();
    if (!mounted) return;

    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final amountCtrl = TextEditingController(
      text: existing == null ? '' : formatNumber(existing.amount),
    );
    int? catId = existing?.categoryId ?? (cats.isNotEmpty ? cats.first.id : null);
    int? pmId = existing?.paymentMethodId ?? (methods.isNotEmpty ? methods.first.id : null);
    BillFrequency freq = existing?.frequency ?? BillFrequency.monthly;
    DateTime due = existing?.nextDueDate ?? DateTime.now().add(const Duration(days: 7));

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                4,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      existing == null ? 'Tambah Tagihan Rutin' : 'Edit Tagihan',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: nameCtrl,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                          labelText: 'Nama Tagihan (mis. Listrik PLN)'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: amountCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [ThousandsFormatter()],
                      decoration: const InputDecoration(
                          labelText: 'Nominal', prefixText: 'Rp '),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<int>(
                      initialValue: catId,
                      decoration: const InputDecoration(labelText: 'Kategori'),
                      items: cats
                          .map((c) => DropdownMenuItem(
                              value: c.id, child: Text(c.name)))
                          .toList(),
                      onChanged: (v) => setModal(() => catId = v),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<int>(
                      initialValue: pmId,
                      decoration:
                          const InputDecoration(labelText: 'Metode Pembayaran'),
                      items: methods
                          .map((m) => DropdownMenuItem(
                              value: m.id, child: Text(m.name)))
                          .toList(),
                      onChanged: (v) => setModal(() => pmId = v),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<BillFrequency>(
                            initialValue: freq,
                            decoration:
                                const InputDecoration(labelText: 'Periode'),
                            items: BillFrequency.values
                                .map((f) => DropdownMenuItem(
                                    value: f, child: Text(f.label)))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setModal(() => freq = v);
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: InkWell(
                            onTap: () async {
                              final p = await showDatePicker(
                                context: ctx,
                                initialDate: due,
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2100),
                                locale: const Locale('id', 'ID'),
                              );
                              if (p != null) setModal(() => due = p);
                            },
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                  labelText: 'Jatuh Tempo'),
                              child: Text(fmtDate(due)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        if (existing != null) ...[
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.expense,
                                side: const BorderSide(color: AppColors.expense),
                                minimumSize: const Size.fromHeight(48),
                              ),
                              onPressed: () async {
                                await _repo.deleteRecurringBill(existing.id!);
                                AppState.instance.dataChanged();
                                if (ctx.mounted) Navigator.pop(ctx);
                              },
                              child: const Text('Hapus'),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          flex: 2,
                          child: FilledButton(
                            onPressed: () async {
                              final amt = parseAmount(amountCtrl.text);
                              if (nameCtrl.text.trim().isEmpty ||
                                  amt <= 0 ||
                                  catId == null) {
                                return;
                              }
                              await _repo.saveRecurringBill(RecurringBill(
                                id: existing?.id,
                                name: nameCtrl.text.trim(),
                                amount: amt,
                                categoryId: catId!,
                                paymentMethodId: pmId,
                                frequency: freq,
                                nextDueDate: due,
                              ));
                              AppState.instance.dataChanged();
                              if (ctx.mounted) Navigator.pop(ctx);
                            },
                            child: const Text('Simpan Tagihan'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = _bills.fold<int>(0, (s, b) => s + b.amount);
    return SoftBlueHeaderBackground(
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
          children: [
            Row(
              children: [
                const Text(
                  'Tagihan Rutin',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                CircleIconButton(
                  icon: Icons.add_rounded,
                  onTap: () => _openEditor(),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SoftCard(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: const BoxDecoration(
                      color: AppColors.primarySoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.receipt_long_rounded,
                        color: AppColors.primary),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total ${_bills.length} Tagihan Aktif',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          rupiah(total),
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (_loading)
              const Center(
                  child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ))
            else if (_bills.isEmpty)
              SoftCard(
                padding: const EdgeInsets.all(28),
                child: Column(
                  children: [
                    Icon(Icons.event_repeat_rounded,
                        size: 40,
                        color: Theme.of(context).colorScheme.onSurfaceVariant),
                    const SizedBox(height: 10),
                    const Text('Belum ada tagihan rutin',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(
                      'Tambahkan listrik, internet, kos, atau langganan agar tidak terlewat.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 14),
                    FilledButton.tonalIcon(
                      onPressed: () => _openEditor(),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Tambah Tagihan'),
                    ),
                  ],
                ),
              )
            else
              ..._bills.map((b) {
                final days = b.daysLeft;
                final isOverdue = days < 0;
                final isUrgent = days >= 0 && days <= 3;
                final badgeColor = isOverdue
                    ? AppColors.expense
                    : (isUrgent ? AppColors.warning : AppColors.primary);
                final badgeText = isOverdue
                    ? 'Lewat ${-days} hari'
                    : (days == 0 ? 'Hari ini' : '$days hari lagi');
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: SoftCard(
                    padding: const EdgeInsets.all(16),
                    onTap: () => _openEditor(b),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color:
                                    Color(b.categoryColor).withValues(alpha: 0.14),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(iconFor(b.categoryIcon),
                                  color: Color(b.categoryColor)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    b.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15),
                                  ),
                                  Text(
                                    '${rupiah(b.amount)} · ${b.frequency.label}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primary,
                                        fontSize: 13.5),
                                  ),
                                ],
                              ),
                            ),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 38),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 14),
                                textStyle: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700),
                              ),
                              onPressed: () => _markPaid(b),
                              child: const Text('Tandai Lunas'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Text(
                              'Jatuh tempo ${fmtDate(b.nextDueDate)}',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 3),
                              decoration: BoxDecoration(
                                color: badgeColor.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                badgeText,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: badgeColor,
                                ),
                              ),
                            ),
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
    );
  }
}
