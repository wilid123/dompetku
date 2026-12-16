import 'package:fl_chart/fl_chart.dart';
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

  Period _period = Period.now(PeriodType.monthly);
  List<Txn> _txns = [];
  Totals _totals = const Totals(0, 0);
  Totals _allTime = const Totals(0, 0);
  List<Budget> _budgets = [];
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
    final txns = await _repo.transactions(
      start: _period.start,
      end: _period.end,
      search: _search.isEmpty ? null : _search,
    );
    final allTime = await _repo.allTimeTotals();
    final budgets = await _repo.budgetsForMonth(DateTime.now());
    final bills = await _repo.recurringBills();
    final soon = bills.where((b) => b.daysLeft <= 7).toList();
    if (!mounted) return;
    setState(() {
      _txns = txns;
      _totals = Totals.of(txns);
      _allTime = allTime;
      _budgets = budgets;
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

  void _setPeriodType(PeriodType type) {
    setState(() => _period = Period.now(type));
    _load();
  }

  void _shiftPeriod(int delta) {
    setState(() => _period = _period.shift(delta));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final name = AppState.instance.userName;

    return SoftBlueHeaderBackground(
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
            children: [
              // Header: avatar + notifikasi
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.primary,
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : 'W',
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 18),
                    ),
                  ),
                  const Spacer(),
                  CircleIconButton(
                    icon: Icons.notifications_none_rounded,
                    hasBadge: _dueSoon.isNotEmpty,
                    onTap: () => AppState.instance.setTab(2),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Sapaan besar 2 baris sesuai referensi
              Text(
                'Halo $name,\nYuk Catat Keuanganmu',
                style: const TextStyle(
                  fontSize: 24,
                  height: 1.22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 16),

              // Search bar berbentuk pil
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
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Banner tagihan jatuh tempo (gaya banner pil gradien biru)
              if (_dueSoon.isNotEmpty) ...[
                GestureDetector(
                  onTap: () => AppState.instance.setTab(2),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(10, 10, 16, 10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: dark
                            ? [const Color(0xFF1D4ED8), const Color(0xFF1E3A8A)]
                            : [const Color(0xFF93C5FD), const Color(0xFFDBEAFE)],
                      ),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.receipt_long_rounded,
                              color: AppColors.primary, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            '${_dueSoon.length} tagihan jatuh tempo dalam 7 hari',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: dark ? Colors.white : const Color(0xFF0F172A),
                            ),
                          ),
                        ),
                        Icon(Icons.arrow_forward_rounded,
                            color: dark ? Colors.white : AppColors.primary),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // Kartu Saldo Utama
              SoftCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Saldo ${_period.label}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 14.5),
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
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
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
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _hideBalance
                                    ? 'Rp ••••••••'
                                    : rupiah(_allTime.net),
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              Text(
                                'Total saldo keseluruhan',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 40),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            textStyle: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w700),
                          ),
                          onPressed: () => AppState.instance.setTab(3),
                          child: const Text('Lihat Laporan'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 2 Tombol Besar: TERIMA & BAYAR
              Row(
                children: [
                  Expanded(
                    child: _ActionPillButton(
                      label: 'Terima',
                      icon: Icons.south_west_rounded,
                      bgColor: dark
                          ? AppColors.income.withValues(alpha: 0.22)
                          : AppColors.incomePastel,
                      fgColor: AppColors.income,
                      onTap: () => _openForm(TxType.income),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ActionPillButton(
                      label: 'Bayar',
                      icon: Icons.north_east_rounded,
                      bgColor: dark
                          ? AppColors.expense.withValues(alpha: 0.22)
                          : AppColors.expensePastel,
                      fgColor: AppColors.expense,
                      onTap: () => _openForm(TxType.expense),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Aksi Cepat (chip pastel seperti "Services" di referensi)
              const Text('Aksi Cepat',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    PastelChip(
                      label: 'Tagihan',
                      icon: Icons.receipt_long_rounded,
                      bgColor: dark
                          ? AppColors.primary.withValues(alpha: 0.25)
                          : AppColors.primarySoft,
                      fgColor: dark ? Colors.white : AppColors.primary,
                      onTap: () => AppState.instance.setTab(2),
                    ),
                    const SizedBox(width: 10),
                    PastelChip(
                      label: 'Anggaran',
                      icon: Icons.donut_large_rounded,
                      bgColor: dark
                          ? AppColors.purple.withValues(alpha: 0.25)
                          : AppColors.purplePastel,
                      fgColor: dark ? Colors.white : AppColors.purple,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const BudgetsScreen()),
                      ),
                    ),
                    const SizedBox(width: 10),
                    PastelChip(
                      label: 'Hutang',
                      icon: Icons.handshake_rounded,
                      bgColor: dark
                          ? AppColors.income.withValues(alpha: 0.25)
                          : AppColors.incomePastel,
                      fgColor: dark ? Colors.white : AppColors.income,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const DebtsScreen()),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Tab Periode: Harian / Mingguan / Bulanan / Tahunan
              Row(
                children: PeriodType.values.map((pt) {
                  final active = _period.type == pt;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: GestureDetector(
                        onTap: () => _setPeriodType(pt),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.primary
                                : (dark ? AppColors.cardDark : Colors.white),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            pt.label,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: active
                                  ? Colors.white
                                  : Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),

              // Navigasi periode ◀ label ▶ + Grafik
              SoftCard(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.chevron_left_rounded),
                          onPressed: () => _shiftPeriod(-1),
                        ),
                        Column(
                          children: [
                            Text(
                              _period.label,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 14.5),
                            ),
                            Text(
                              'Selisih: ${rupiah(_totals.net)}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: _totals.net >= 0
                                    ? AppColors.income
                                    : AppColors.expense,
                              ),
                            ),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.chevron_right_rounded),
                          onPressed: () => _shiftPeriod(1),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 135,
                      child: _PeriodBarChart(period: _period, txns: _txns),
                    ),
                  ],
                ),
              ),

              // Progress Anggaran bulan ini (bila ada)
              if (_budgets.isNotEmpty) ...[
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Anggaran Bulan Ini',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15)),
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const BudgetsScreen()),
                      ),
                      child: const Text('Kelola'),
                    ),
                  ],
                ),
                SoftCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: _budgets.take(3).map((b) {
                      final pct = (b.ratio * 100).round();
                      final barColor = b.ratio > 1
                          ? AppColors.expense
                          : (b.ratio >= 0.8
                              ? AppColors.warning
                              : AppColors.primary);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(b.categoryName,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13.5)),
                                Text('$pct%',
                                    style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                        color: barColor)),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: b.ratio.clamp(0, 1),
                                minHeight: 8,
                                backgroundColor: barColor.withValues(alpha: 0.15),
                                color: barColor,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
              const SizedBox(height: 18),

              // Daftar Transaksi
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _search.isEmpty ? 'Transaksi' : 'Hasil Pencarian',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  Text(
                    '${_txns.length} catatan',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (_loading)
                const Center(
                    child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ))
              else if (_txns.isEmpty)
                SoftCard(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    children: [
                      Icon(Icons.account_balance_wallet_outlined,
                          size: 40,
                          color: Theme.of(context).colorScheme.onSurfaceVariant),
                      const SizedBox(height: 10),
                      const Text('Belum ada transaksi di periode ini',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(
                        'Tekan tombol Terima atau Bayar di atas untuk mulai mencatat.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ..._txns.map(
                  (t) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TxnTile(
                      txn: t,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => TxnDetailScreen(txnId: t.id!)),
                      ),
                    ),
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
  final VoidCallback onTap;

  const _ActionPillButton({
    required this.label,
    required this.icon,
    required this.bgColor,
    required this.fgColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: fgColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: Colors.white, size: 17),
              ),
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: fgColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PeriodBarChart extends StatelessWidget {
  final Period period;
  final List<Txn> txns;

  const _PeriodBarChart({required this.period, required this.txns});

  @override
  Widget build(BuildContext context) {
    final count = period.bucketCount;
    final inc = List<double>.filled(count, 0);
    final exp = List<double>.filled(count, 0);
    for (final t in txns) {
      final i = period.bucketOf(t.date);
      if (i >= 0 && i < count) {
        if (t.isIncome) {
          inc[i] += t.amount.toDouble();
        } else {
          exp[i] += t.amount.toDouble();
        }
      }
    }
    double maxVal = 0;
    for (var i = 0; i < count; i++) {
      if (inc[i] > maxVal) maxVal = inc[i];
      if (exp[i] > maxVal) maxVal = exp[i];
    }
    if (maxVal == 0) {
      return Center(
        child: Text(
          'Belum ada data grafik',
          style: TextStyle(
            fontSize: 12.5,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    final barWidth = count > 20 ? 3.5 : (count > 10 ? 7.0 : 10.0);
    return BarChart(
      BarChartData(
        maxY: maxVal * 1.15,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, _, rod, rodIdx) {
              final lbl = rodIdx == 0 ? 'Masuk' : 'Keluar';
              return BarTooltipItem(
                '$lbl\n${rupiahCompact(rod.toY)}',
                const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 11.5),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              getTitlesWidget: (val, _) {
                final i = val.toInt();
                if (i < 0 || i >= count) return const SizedBox.shrink();
                final s = period.bucketLabel(i);
                if (s.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Text(s, style: const TextStyle(fontSize: 10.5)),
                );
              },
            ),
          ),
        ),
        barGroups: List.generate(count, (i) {
          return BarChartGroupData(
            x: i,
            barsSpace: 2,
            barRods: [
              BarChartRodData(
                toY: inc[i],
                width: barWidth,
                color: AppColors.income,
                borderRadius: BorderRadius.circular(4),
              ),
              BarChartRodData(
                toY: exp[i],
                width: barWidth,
                color: AppColors.expense,
                borderRadius: BorderRadius.circular(4),
              ),
            ],
          );
        }),
      ),
    );
  }
}
