import 'package:flutter/material.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/format.dart';
import '../../core/period.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../widgets/ui_kit.dart';
import '../more/budgets_screen.dart';
import '../more/debts_screen.dart';
import '../more/manage_master_screen.dart';
import '../quick_scan/quick_scan.dart';
import '../quick_scan/scan_bridge.dart';
import '../transaction/txn_detail_screen.dart';
import '../transaction/txn_form_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _repo = Repository.instance;
  final _searchCtrl = TextEditingController();

  /// `null` berarti tab "Semua" (tanpa batas tanggal).
  Period? _period;
  List<Txn> _txns = [];
  Map<int, int> _runningBalance = {};
  Totals _totals = const Totals(0, 0);
  Totals _allTime = const Totals(0, 0);
  List<RecurringBill> _dueSoon = [];
  String _search = '';
  bool _hideBalance = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    AppState.instance.addListener(_onStateChanged);
    _load();
  }

  void _onStateChanged() => _load();

  @override
  void dispose() {
    AppState.instance.removeListener(_onStateChanged);
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    // Ambil seluruh transaksi untuk menghitung saldo berjalan kumulatif yang akurat.
    final allTxns = await _repo.transactions();
    final chronological = List<Txn>.from(allTxns)
      ..sort((a, b) {
        final cmp = a.date.compareTo(b.date);
        return cmp != 0 ? cmp : (a.id ?? 0).compareTo(b.id ?? 0);
      });
    final running = <int, int>{};
    var bal = 0;
    for (final t in chronological) {
      bal += t.signedAmount;
      if (t.id != null) running[t.id!] = bal;
    }

    final txns = await _repo.transactions(
      start: _period?.start,
      end: _period?.end,
      search: _search.isEmpty ? null : _search,
    );
    final allTime = Totals.of(allTxns);
    final bills = await _repo.recurringBills();
    final soon = bills.where((b) => b.daysLeft <= 7).toList();
    if (!mounted) return;
    setState(() {
      _txns = txns;
      _runningBalance = running;
      _totals = Totals.of(txns);
      _allTime = allTime;
      _dueSoon = soon;
      _loading = false;
    });
  }

  Future<void> _openForm(TxType type) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TxnFormScreen(initialType: type)),
    );
  }

  void _selectAllPeriod() {
    setState(() => _period = null);
    _load();
  }

  void _setPeriodType(PeriodType type) {
    setState(() => _period = Period.now(type));
    _load();
  }

  void _shiftPeriod(int delta) {
    if (_period == null) return;
    setState(() => _period = _period!.shift(delta));
    _load();
  }

  /// Kelompokkan daftar transaksi (yang sudah terurut terbaru → terlama) per hari.
  List<(DateTime, List<Txn>)> _groupByDate(List<Txn> list) {
    final groups = <(DateTime, List<Txn>)>[];
    for (final t in list) {
      final d = dayStart(t.date);
      if (groups.isEmpty || !sameDay(groups.last.$1, d)) {
        groups.add((d, [t]));
      } else {
        groups.last.$2.add(t);
      }
    }
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final name = AppState.instance.userName;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final grouped = _groupByDate(_txns);

    return SoftBlueHeaderBackground(
      child: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: EdgeInsets.fromLTRB(18, 14, 18, bottomInset + 84),
                children: [
                  // Header: Foto profil sejajar teks sapaan + logo Dompetku di kanan atas
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const UserAvatar(radius: 26),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Halo $name,\nYuk Catat Keuanganmu',
                          style: const TextStyle(
                            fontSize: 19.5,
                            height: 1.24,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.9),
                            width: 2,
                          ),
                          boxShadow: softShadow(context),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.asset(
                          'assets/icon/wallet_mark.png',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Search bar pil
                  Container(
                    decoration: BoxDecoration(
                      color: dark ? AppColors.cardDark : Colors.white,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: softShadow(context),
                    ),
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (v) {
                        _search = v;
                        _load();
                      },
                      decoration: InputDecoration(
                        hintText: 'Cari transaksi atau kategori...',
                        filled: false,
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _search.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded, size: 19),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  _search = '';
                                  _load();
                                },
                              )
                            : IconButton(
                                icon: const Icon(Icons.tune_rounded, size: 20),
                                onPressed: () => AppState.instance.setTab(3),
                              ),
                        border: InputBorder.none,
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 13),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Banner tagihan jatuh tempo (bila ada)
                  if (_dueSoon.isNotEmpty) ...[
                    GestureDetector(
                      onTap: () => AppState.instance.setTab(2),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(10, 9, 16, 9),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: dark
                                ? [
                                    const Color(0xFF1D4ED8),
                                    const Color(0xFF1E3A8A)
                                  ]
                                : [
                                    const Color(0xFF93C5FD),
                                    const Color(0xFFDBEAFE)
                                  ],
                          ),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.receipt_long_rounded,
                                  color: AppColors.primary, size: 18),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '${_dueSoon.length} tagihan jatuh tempo dalam 7 hari',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: dark
                                      ? Colors.white
                                      : const Color(0xFF0F172A),
                                ),
                              ),
                            ),
                            Icon(Icons.arrow_forward_rounded,
                                size: 19,
                                color:
                                    dark ? Colors.white : AppColors.primary),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Kartu Saldo Utama (tetap di atas)
                  SoftCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _period == null
                                    ? 'Saldo Keseluruhan'
                                    : 'Saldo ${_period!.label}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14),
                              ),
                            ),
                            GestureDetector(
                              onTap: () =>
                                  setState(() => _hideBalance = !_hideBalance),
                              child: Icon(
                                _hideBalance
                                    ? Icons.visibility_off_rounded
                                    : Icons.visibility_rounded,
                                size: 20,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _hideBalance
                              ? 'Masuk ••• · Keluar •••'
                              : 'Masuk ${rupiah(_totals.income)} · Keluar ${rupiah(_totals.expense)}',
                          style: TextStyle(
                            fontSize: 12,
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Text(
                                _hideBalance
                                    ? 'Rp ••••••••'
                                    : rupiah(_allTime.net),
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                  color: _allTime.net < 0
                                      ? AppColors.expense
                                      : null,
                                ),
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
                              onPressed: () => AppState.instance.setTab(3),
                              child: const Text('Lihat Laporan'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Menu 1 baris (4 fitur yang belum ada di footer, tanpa tulisan "Fitur")
                  SoftCard(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: _FeatureMenuTile(
                            label: 'Anggaran',
                            icon: Icons.donut_large_rounded,
                            color: const Color(0xFF7C3AED),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const BudgetsScreen()),
                            ),
                          ),
                        ),
                        Expanded(
                          child: _FeatureMenuTile(
                            label: 'Hutang',
                            icon: Icons.handshake_rounded,
                            color: const Color(0xFF16A34A),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const DebtsScreen()),
                            ),
                          ),
                        ),
                        Expanded(
                          child: _FeatureMenuTile(
                            label: 'Kategori',
                            icon: Icons.category_rounded,
                            color: const Color(0xFFEA580C),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      const ManageCategoriesScreen()),
                            ),
                          ),
                        ),
                        Expanded(
                          child: _FeatureMenuTile(
                            label: 'Metode',
                            icon: Icons.account_balance_wallet_rounded,
                            color: const Color(0xFFD97706),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      const ManagePaymentMethodsScreen()),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Tab Periode: Semua · Harian · Mingguan · Bulanan · Tahunan
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _PeriodTabPill(
                          label: 'Semua',
                          active: _period == null,
                          onTap: _selectAllPeriod,
                        ),
                        ...PeriodType.values.map(
                          (pt) => Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: _PeriodTabPill(
                              label: pt.label,
                              active: _period?.type == pt,
                              onTap: () => _setPeriodType(pt),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_period != null) ...[
                    const SizedBox(height: 8),
                    SoftCard(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 3),
                      radius: 999,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.chevron_left_rounded),
                            onPressed: () => _shiftPeriod(-1),
                          ),
                          Text(
                            _period!.label,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 13.5),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.chevron_right_rounded),
                            onPressed: () => _shiftPeriod(1),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),

                  // Buku Kas / Riwayat Transaksi (3 kolom: Tanggal | Terima | Bayar + Saldo berjalan)
                  SoftCard(
                    padding: EdgeInsets.zero,
                    radius: 22,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: Column(
                        children: [
                          // Header kolom
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 11),
                            color: dark
                                ? Colors.white.withValues(alpha: 0.05)
                                : const Color(0xFFF1F5FB),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 5,
                                  child: Text(
                                    _search.isEmpty ? 'Tanggal' : 'Pencarian',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                                const Expanded(
                                  flex: 3,
                                  child: Text(
                                    'Terima',
                                    textAlign: TextAlign.right,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5,
                                      color: AppColors.income,
                                    ),
                                  ),
                                ),
                                const Expanded(
                                  flex: 3,
                                  child: Text(
                                    'Bayar',
                                    textAlign: TextAlign.right,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5,
                                      color: AppColors.expense,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          if (_loading)
                            const Padding(
                              padding: EdgeInsets.all(28),
                              child: CircularProgressIndicator(),
                            )
                          else if (grouped.isEmpty)
                            Padding(
                              padding: const EdgeInsets.all(28),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.account_balance_wallet_outlined,
                                    size: 36,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                                  const SizedBox(height: 8),
                                  const Text('Belum ada transaksi',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Tekan tombol Terima atau Bayar di bawah untuk mulai mencatat.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            ...grouped.map((group) {
                              final date = group.$1;
                              final items = group.$2;
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Header grup tanggal (mis. Rab, 16 Des 2026)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 7),
                                    color: dark
                                        ? Colors.white.withValues(alpha: 0.03)
                                        : const Color(0xFFF8FAFC),
                                    child: Text(
                                      fmtDateDay(date),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12.5,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                      ),
                                    ),
                                  ),
                                  ...items.map((t) {
                                    final saldoAfter =
                                        _runningBalance[t.id] ?? 0;
                                    return _LedgerRow(
                                      txn: t,
                                      saldoAfter: saldoAfter,
                                      hideBalance: _hideBalance,
                                      onTap: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              TxnDetailScreen(txnId: t.id!),
                                        ),
                                      ),
                                    );
                                  }),
                                ],
                              );
                            }),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Tombol TERIMA & BAYAR FIXED tepat di atas Floating Footer
          Positioned(
            left: 18,
            right: 18,
            bottom: bottomInset + 10,
            child: Row(
              children: [
                Expanded(
                  child: _ActionPillButton(
                    label: 'Terima',
                    icon: Icons.south_west_rounded,
                    bgColor: dark
                        ? const Color(0xFF14532D)
                        : AppColors.incomePastel,
                    fgColor: dark ? const Color(0xFF86EFAC) : AppColors.income,
                    iconBg: AppColors.income,
                    onTap: () => _openForm(TxType.income),
                  ),
                ),
                if (supportsScan) ...[
                  const SizedBox(width: 10),
                  IconButton.filled(
                    tooltip: 'Quick Scan',
                    iconSize: 26,
                    padding: const EdgeInsets.all(13),
                    onPressed: () => startQuickScan(context),
                    icon: const Icon(Icons.document_scanner_outlined),
                  ),
                ],
                const SizedBox(width: 12),
                Expanded(
                  child: _ActionPillButton(
                    label: 'Bayar',
                    icon: Icons.north_east_rounded,
                    bgColor: dark
                        ? const Color(0xFF7F1D1D)
                        : AppColors.expensePastel,
                    fgColor:
                        dark ? const Color(0xFFFCA5A5) : AppColors.expense,
                    iconBg: AppColors.expense,
                    onTap: () => _openForm(TxType.expense),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PeriodTabPill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _PeriodTabPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        decoration: BoxDecoration(
          color: active
              ? AppColors.primary
              : (dark ? AppColors.cardDark : Colors.white),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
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

class _LedgerRow extends StatelessWidget {
  final Txn txn;
  final int saldoAfter;
  final bool hideBalance;
  final VoidCallback onTap;

  const _LedgerRow({
    required this.txn,
    required this.saldoAfter,
    required this.hideBalance,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final dividerColor = Theme.of(context).dividerColor.withValues(alpha: 0.14);
    final title = txn.note.isNotEmpty ? txn.note : txn.categoryName;
    final subtitleParts = <String>[
      fmtTime(txn.date),
      if (txn.note.isNotEmpty) txn.categoryName,
      if (txn.paymentMethodName.isNotEmpty) txn.paymentMethodName,
    ];

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: dividerColor)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(right: 7, top: 6),
                          decoration: BoxDecoration(
                            color: Color(txn.categoryColor),
                            shape: BoxShape.circle,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 6,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              height: 1.32,
                            ),
                          ),
                        ),
                        if (txn.attachmentCount > 0) ...[
                          const SizedBox(width: 4),
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Icon(Icons.attach_file_rounded,
                                size: 14,
                                color: Theme.of(context).colorScheme.primary),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      txn.isIncome ? formatNumber(txn.amount) : '',
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: AppColors.income,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      !txn.isIncome ? formatNumber(txn.amount) : '',
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: AppColors.expense,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      subtitleParts.join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: muted),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    hideBalance
                        ? 'Saldo •••'
                        : 'Saldo ${formatNumber(saldoAfter)}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: saldoAfter < 0 ? AppColors.expense : muted,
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
}

class _FeatureMenuTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _FeatureMenuTile({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: dark ? 0.24 : 0.13),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(icon, color: color, size: 23),
              ),
              const SizedBox(height: 5),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionPillButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color bgColor;
  final Color fgColor;
  final Color iconBg;
  final VoidCallback onTap;

  const _ActionPillButton({
    required this.label,
    required this.icon,
    required this.bgColor,
    required this.fgColor,
    required this.iconBg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.35 : 0.10),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: iconBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: Colors.white, size: 17),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: fgColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
