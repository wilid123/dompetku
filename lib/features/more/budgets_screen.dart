import 'package:flutter/material.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/format.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../widgets/ui_kit.dart';

class BudgetsScreen extends StatefulWidget {
  const BudgetsScreen({super.key});

  @override
  State<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends State<BudgetsScreen> {
  final _repo = Repository.instance;
  List<Budget> _budgets = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await _repo.budgetsForMonth(DateTime.now());
    if (!mounted) return;
    setState(() {
      _budgets = list;
      _loading = false;
    });
  }

  Future<void> _openEditor([Budget? existing]) async {
    final cats = await _repo.categories(type: TxType.expense);
    if (!mounted) return;
    int? catId = existing?.categoryId ?? (cats.isNotEmpty ? cats.first.id : null);
    final amtCtrl = TextEditingController(
      text: existing == null ? '' : formatNumber(existing.amount),
    );

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(
              20, 4, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                existing == null ? 'Atur Anggaran Bulanan' : 'Ubah Anggaran',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<int>(
                initialValue: catId,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: cats
                    .map((c) =>
                        DropdownMenuItem(value: c.id, child: Text(c.name)))
                    .toList(),
                onChanged: existing == null
                    ? (v) => setModal(() => catId = v)
                    : null,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amtCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [ThousandsFormatter()],
                decoration: const InputDecoration(
                    labelText: 'Batas per Bulan', prefixText: 'Rp '),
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
                          await _repo.deleteBudget(existing.id!);
                          AppState.instance.dataChanged();
                          if (ctx.mounted) Navigator.pop(ctx);
                          _load();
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
                        final amt = parseAmount(amtCtrl.text);
                        if (catId == null || amt <= 0) return;
                        await _repo.saveBudget(catId!, amt);
                        AppState.instance.dataChanged();
                        if (ctx.mounted) Navigator.pop(ctx);
                        _load();
                      },
                      child: const Text('Simpan'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
                        'Anggaran Bulanan',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                    ),
                    CircleIconButton(
                      icon: Icons.add_rounded,
                      onTap: () => _openEditor(),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _budgets.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: SoftCard(
                                padding: const EdgeInsets.all(28),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.donut_large_rounded,
                                        size: 42, color: AppColors.primary),
                                    const SizedBox(height: 10),
                                    const Text('Belum ada anggaran',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w700)),
                                    const SizedBox(height: 6),
                                    const Text(
                                      'Tetapkan batas pengeluaran per kategori agar keuangan lebih terkendali.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(fontSize: 12.5),
                                    ),
                                    const SizedBox(height: 14),
                                    FilledButton.tonalIcon(
                                      onPressed: () => _openEditor(),
                                      icon: const Icon(Icons.add_rounded),
                                      label: const Text('Tambah Anggaran'),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(20),
                            itemCount: _budgets.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (_, i) {
                              final b = _budgets[i];
                              final pct = (b.ratio * 100).round();
                              final barColor = b.ratio > 1
                                  ? AppColors.expense
                                  : (b.ratio >= 0.8
                                      ? AppColors.warning
                                      : AppColors.income);
                              return SoftCard(
                                onTap: () => _openEditor(b),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 40,
                                          height: 40,
                                          decoration: BoxDecoration(
                                            color: Color(b.categoryColor)
                                                .withValues(alpha: 0.14),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(iconFor(b.categoryIcon),
                                              color: Color(b.categoryColor),
                                              size: 20),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(b.categoryName,
                                                  style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      fontSize: 15)),
                                              Text(
                                                '${rupiah(b.spent)} / ${rupiah(b.amount)}',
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
                                        Text(
                                          '$pct%',
                                          style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 15,
                                              color: barColor),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(999),
                                      child: LinearProgressIndicator(
                                        value: b.ratio.clamp(0, 1),
                                        minHeight: 9,
                                        backgroundColor:
                                            barColor.withValues(alpha: 0.15),
                                        color: barColor,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      b.remaining >= 0
                                          ? 'Sisa ${rupiah(b.remaining)}'
                                          : 'Melebihi ${rupiah(-b.remaining)}',
                                      style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: barColor),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
