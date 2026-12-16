import 'package:flutter/material.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../widgets/ui_kit.dart';

class ManageCategoriesScreen extends StatefulWidget {
  const ManageCategoriesScreen({super.key});

  @override
  State<ManageCategoriesScreen> createState() => _ManageCategoriesScreenState();
}

class _ManageCategoriesScreenState extends State<ManageCategoriesScreen> {
  final _repo = Repository.instance;
  TxType _tab = TxType.expense;
  List<Category> _items = [];
  bool _loading = true;

  static const _pickableIcons = [
    'food',
    'coffee',
    'transport',
    'fuel',
    'shopping',
    'groceries',
    'bill',
    'electric',
    'water',
    'wifi',
    'phone',
    'home',
    'health',
    'fun',
    'education',
    'family',
    'gift',
    'pet',
    'travel',
    'salary',
    'bonus',
    'sales',
    'transfer_in',
    'savings',
    'invest',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await _repo.categories(type: _tab);
    if (!mounted) return;
    setState(() {
      _items = list;
      _loading = false;
    });
  }

  Future<void> _openEditor([Category? existing]) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    int color = existing?.color ?? kCategoryColors.first;
    String icon = existing?.icon ??
        (_tab == TxType.income ? 'salary' : 'shopping');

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
                Text(
                  existing == null
                      ? 'Tambah Kategori ${_tab.label}'
                      : 'Edit Kategori',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Nama Kategori'),
                ),
                const SizedBox(height: 14),
                const Text('Warna',
                    style:
                        TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: kCategoryColors.map((c) {
                    return GestureDetector(
                      onTap: () => setModal(() => color = c),
                      child: CircleAvatar(
                        radius: 15,
                        backgroundColor: Color(c),
                        child: color == c
                            ? const Icon(Icons.check,
                                size: 16, color: Colors.white)
                            : null,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                const Text('Ikon',
                    style:
                        TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _pickableIcons.map((k) {
                    final sel = icon == k;
                    return GestureDetector(
                      onTap: () => setModal(() => icon = k),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: sel
                              ? Color(color)
                              : Color(color).withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          iconFor(k),
                          size: 20,
                          color: sel ? Colors.white : Color(color),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    if (existing != null && !existing.isDefault) ...[
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.expense,
                            side: const BorderSide(color: AppColors.expense),
                            minimumSize: const Size.fromHeight(48),
                          ),
                          onPressed: () async {
                            final ok = await _repo.deleteCategory(existing.id!);
                            if (!ctx.mounted) return;
                            if (!ok) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      'Kategori tidak bisa dihapus karena masih dipakai transaksi'),
                                ),
                              );
                              return;
                            }
                            AppState.instance.dataChanged();
                            Navigator.pop(ctx);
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
                          if (nameCtrl.text.trim().isEmpty) return;
                          await _repo.saveCategory(Category(
                            id: existing?.id,
                            name: nameCtrl.text.trim(),
                            type: existing?.type ?? _tab,
                            icon: icon,
                            color: color,
                            isDefault: existing?.isDefault ?? false,
                          ));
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
                        'Kelola Kategori',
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
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<TxType>(
                    segments: const [
                      ButtonSegment(
                          value: TxType.expense, label: Text('Bayar')),
                      ButtonSegment(
                          value: TxType.income, label: Text('Terima')),
                    ],
                    selected: {_tab},
                    onSelectionChanged: (s) {
                      setState(() {
                        _tab = s.first;
                        _loading = true;
                      });
                      _load();
                    },
                  ),
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                        itemCount: _items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final c = _items[i];
                          final col = Color(c.color);
                          return SoftCard(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                            radius: 20,
                            onTap: () => _openEditor(c),
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: col.withValues(alpha: 0.16),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(iconFor(c.icon),
                                      color: col, size: 21),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(c.name,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 14.5)),
                                      if (c.isDefault)
                                        Text('Bawaan · tap untuk ubah warna',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            )),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.edit_outlined, size: 19),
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

class ManagePaymentMethodsScreen extends StatefulWidget {
  const ManagePaymentMethodsScreen({super.key});

  @override
  State<ManagePaymentMethodsScreen> createState() =>
      _ManagePaymentMethodsScreenState();
}

class _ManagePaymentMethodsScreenState
    extends State<ManagePaymentMethodsScreen> {
  final _repo = Repository.instance;
  List<PaymentMethod> _items = [];
  bool _loading = true;

  static const _methodIcons = ['cash', 'bank', 'qris', 'ewallet', 'card'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await _repo.paymentMethods(onlyActive: false);
    if (!mounted) return;
    setState(() {
      _items = list;
      _loading = false;
    });
  }

  Future<void> _openEditor([PaymentMethod? existing]) async {
    final ctrl = TextEditingController(text: existing?.name ?? '');
    String icon = existing?.icon ?? 'ewallet';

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
                existing == null
                    ? 'Tambah Metode Pembayaran'
                    : 'Edit Metode Pembayaran',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                textCapitalization: TextCapitalization.words,
                decoration:
                    const InputDecoration(labelText: 'Nama (mis. GoPay, BCA)'),
              ),
              const SizedBox(height: 14),
              const Text('Ikon',
                  style:
                      TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                children: _methodIcons.map((k) {
                  final sel = icon == k;
                  return GestureDetector(
                    onTap: () => setModal(() => icon = k),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: sel ? AppColors.primary : AppColors.primarySoft,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        iconFor(k),
                        color: sel ? Colors.white : AppColors.primary,
                      ),
                    ),
                  );
                }).toList(),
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
                          final ok =
                              await _repo.deletePaymentMethod(existing.id!);
                          if (!ctx.mounted) return;
                          if (!ok) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              const SnackBar(
                                content: Text(
                                    'Metode tidak bisa dihapus karena masih dipakai transaksi'),
                              ),
                            );
                            return;
                          }
                          AppState.instance.dataChanged();
                          Navigator.pop(ctx);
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
                        if (ctrl.text.trim().isEmpty) return;
                        await _repo.savePaymentMethod(PaymentMethod(
                          id: existing?.id,
                          name: ctrl.text.trim(),
                          icon: icon,
                        ));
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
                        'Metode Pembayaran',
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
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                        itemCount: _items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final m = _items[i];
                          return SoftCard(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                            radius: 20,
                            onTap: () => _openEditor(m),
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primarySoft,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(iconFor(m.icon),
                                      color: AppColors.primary, size: 21),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(m.name,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14.5)),
                                ),
                                const Icon(Icons.edit_outlined, size: 19),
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
