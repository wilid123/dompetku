import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/format.dart';
import '../../core/period.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../services/export_service.dart';
import '../../widgets/ui_kit.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final _repo = Repository.instance;

  Period _period = Period.now(PeriodType.monthly);
  DateTimeRange? _customRange;
  TxType? _typeFilter; // null = Semua
  int? _methodFilter;
  bool _includeDebt = false;

  List<PaymentMethod> _methods = [];
  List<Txn> _txns = [];
  bool _loading = true;
  bool _exporting = false;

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

  DateTime get _start => _customRange?.start ?? _period.start;
  DateTime get _end => _customRange == null
      ? _period.end
      : DateTime(_customRange!.end.year, _customRange!.end.month,
          _customRange!.end.day + 1);

  String get _periodLabel => _customRange == null
      ? '${_period.type.label} · ${_period.label}'
      : '${fmtDate(_customRange!.start)} - ${fmtDate(_customRange!.end)}';

  Future<void> _load() async {
    final methods = await _repo.paymentMethods();
    final txns = await _repo.transactions(
      start: _start,
      end: _end,
      type: _typeFilter,
      paymentMethodId: _methodFilter,
      includeDebt: _includeDebt,
    );
    if (!mounted) return;
    setState(() {
      _methods = methods;
      _txns = txns;
      _loading = false;
    });
  }

  Future<void> _pickPeriodSheet() async {
    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Pilih Periode Laporan',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            ...PeriodType.values.map((pt) => ListTile(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  title: Text(pt.label,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  trailing: _customRange == null && _period.type == pt
                      ? const Icon(Icons.check_rounded,
                          color: AppColors.primary)
                      : null,
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _customRange = null;
                      _period = Period.now(pt);
                    });
                    _load();
                  },
                )),
            ListTile(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              leading: const Icon(Icons.date_range_rounded,
                  color: AppColors.primary),
              title: const Text('Rentang Tanggal Custom',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              onTap: () async {
                Navigator.pop(ctx);
                final r = await showDateRangePicker(
                  context: context,
                  firstDate: DateTime(2015),
                  lastDate: DateTime(2100),
                  locale: const Locale('id', 'ID'),
                  initialDateRange: _customRange ??
                      DateTimeRange(
                        start: _period.start,
                        end: _period.end.subtract(const Duration(days: 1)),
                      ),
                );
                if (r != null) {
                  setState(() => _customRange = r);
                  _load();
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _export(bool pdf) async {
    if (_txns.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak ada transaksi untuk diekspor')),
      );
      return;
    }
    setState(() => _exporting = true);
    try {
      if (pdf) {
        await ExportService.exportPdf(periodLabel: _periodLabel, txns: _txns);
      } else {
        await ExportService.exportExcel(periodLabel: _periodLabel, txns: _txns);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal export: $e')),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final totals = Totals.of(_txns);
    final catSummary = CategorySummary.of(_txns);
    final pmSummary = MethodSummary.of(_txns);
    final donutTotal = catSummary.fold<int>(0, (s, c) => s + c.total);
    final chartTitle = _typeFilter == null
        ? 'Semua Transaksi per Kategori'
        : (_typeFilter == TxType.income
            ? 'Pemasukan per Kategori'
            : 'Pengeluaran per Kategori');

    return SoftBlueHeaderBackground(
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
          children: [
            Row(
              children: [
                const Text(
                  'Laporan',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                CircleIconButton(
                  icon: Icons.filter_list_rounded,
                  onTap: _pickPeriodSheet,
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Pemilih periode berbentuk pil + geser kiri/kanan
            Row(
              children: [
                if (_customRange == null)
                  IconButton(
                    icon: const Icon(Icons.chevron_left_rounded),
                    onPressed: () {
                      setState(() => _period = _period.shift(-1));
                      _load();
                    },
                  ),
                Expanded(
                  child: GestureDetector(
                    onTap: _pickPeriodSheet,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 11),
                      decoration: BoxDecoration(
                        color: dark ? AppColors.cardDark : Colors.white,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: softShadow(context),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              _periodLabel,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 13.5),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.keyboard_arrow_down_rounded,
                              size: 20),
                        ],
                      ),
                    ),
                  ),
                ),
                if (_customRange == null)
                  IconButton(
                    icon: const Icon(Icons.chevron_right_rounded),
                    onPressed: () {
                      setState(() => _period = _period.shift(1));
                      _load();
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Filter Jenis (Semua / Masuk / Keluar)
            Row(
              children: [
                _FilterPill(
                  label: 'Semua',
                  active: _typeFilter == null,
                  activeBg: AppColors.primary,
                  inactiveBg: dark ? AppColors.cardDark : Colors.white,
                  inactiveFg: Theme.of(context).colorScheme.onSurface,
                  onTap: () {
                    setState(() => _typeFilter = null);
                    _load();
                  },
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: 'Masuk',
                  active: _typeFilter == TxType.income,
                  activeBg: AppColors.income,
                  inactiveBg: dark
                      ? AppColors.income.withValues(alpha: 0.2)
                      : AppColors.incomePastel,
                  inactiveFg: AppColors.income,
                  onTap: () {
                    setState(() => _typeFilter = TxType.income);
                    _load();
                  },
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: 'Keluar',
                  active: _typeFilter == TxType.expense,
                  activeBg: AppColors.expense,
                  inactiveBg: dark
                      ? AppColors.expense.withValues(alpha: 0.2)
                      : AppColors.expensePastel,
                  inactiveFg: AppColors.expense,
                  onTap: () {
                    setState(() => _typeFilter = TxType.expense);
                    _load();
                  },
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Filter metode pembayaran + toggle hutang/piutang
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('Semua Metode'),
                    selected: _methodFilter == null,
                    showCheckmark: false,
                    shape: const StadiumBorder(),
                    onSelected: (_) {
                      setState(() => _methodFilter = null);
                      _load();
                    },
                  ),
                  ..._methods.map((m) => Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: ChoiceChip(
                          label: Text(m.name),
                          selected: _methodFilter == m.id,
                          showCheckmark: false,
                          shape: const StadiumBorder(),
                          onSelected: (_) {
                            setState(() => _methodFilter = m.id);
                            _load();
                          },
                        ),
                      )),
                ],
              ),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Sertakan hutang/piutang',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
              value: _includeDebt,
              onChanged: (v) {
                setState(() => _includeDebt = v);
                _load();
              },
            ),

            // Kartu Ringkasan
            SoftCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
              child: Row(
                children: [
                  Expanded(
                    child: _StatCol(
                        'Total Masuk', rupiah(totals.income), AppColors.income),
                  ),
                  Expanded(
                    child: _StatCol('Total Keluar', rupiah(totals.expense),
                        AppColors.expense),
                  ),
                  Expanded(
                    child: _StatCol(
                        'Selisih', rupiah(totals.net), AppColors.primary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Grafik Donat Kategori
            SoftCard(
              padding: const EdgeInsets.all(18),
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : catSummary.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 28),
                          child: Center(
                              child: Text('Belum ada data pada periode ini')),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              chartTitle,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 14.5),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                SizedBox(
                                  width: 140,
                                  height: 140,
                                  child: PieChart(
                                    PieChartData(
                                      centerSpaceRadius: 36,
                                      sectionsSpace: 2,
                                      sections: catSummary.map((c) {
                                        return PieChartSectionData(
                                          value: c.total.toDouble(),
                                          color: Color(c.color),
                                          radius: 28,
                                          showTitle: false,
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: catSummary.map((c) {
                                      final pct = donutTotal == 0
                                          ? 0
                                          : (c.total * 100 / donutTotal)
                                              .round();
                                      final isInc = c.type == TxType.income;
                                      return Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 8),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 10,
                                              height: 10,
                                              decoration: BoxDecoration(
                                                color: Color(c.color),
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    '${c.name} ($pct%)',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                        fontSize: 12.5,
                                                        fontWeight:
                                                            FontWeight.w600),
                                                  ),
                                                  Text(
                                                    '${isInc ? '+' : '-'}${rupiah(c.total)}',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: isInc
                                                          ? AppColors.income
                                                          : AppColors.expense,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
            ),
            const SizedBox(height: 14),

            // Rekap per Metode Pembayaran
            if (pmSummary.isNotEmpty) ...[
              SoftCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Rekap per Metode Pembayaran',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 14.5)),
                    const SizedBox(height: 10),
                    ...pmSummary.map((m) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(m.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600)),
                              ),
                              if (m.income > 0)
                                Text(
                                  '+${rupiahCompact(m.income)}  ',
                                  style: const TextStyle(
                                      color: AppColors.income,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13),
                                ),
                              if (m.expense > 0)
                                Text(
                                  '-${rupiahCompact(m.expense)}',
                                  style: const TextStyle(
                                      color: AppColors.expense,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13),
                                ),
                            ],
                          ),
                        )),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Tombol Export PDF & Export Excel
            Row(
              children: [
                Expanded(
                  child: Material(
                    color: dark
                        ? AppColors.expense.withValues(alpha: 0.22)
                        : AppColors.expensePastel,
                    borderRadius: BorderRadius.circular(999),
                    child: InkWell(
                      onTap: _exporting ? null : () => _export(true),
                      borderRadius: BorderRadius.circular(999),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.picture_as_pdf_rounded,
                                color: AppColors.expense, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              _exporting ? 'Memproses...' : 'Export PDF',
                              style: const TextStyle(
                                  color: AppColors.expense,
                                  fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Material(
                    color: dark
                        ? AppColors.income.withValues(alpha: 0.22)
                        : AppColors.incomePastel,
                    borderRadius: BorderRadius.circular(999),
                    child: InkWell(
                      onTap: _exporting ? null : () => _export(false),
                      borderRadius: BorderRadius.circular(999),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.table_chart_rounded,
                                color: AppColors.income, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              _exporting ? 'Memproses...' : 'Export Excel',
                              style: const TextStyle(
                                  color: AppColors.income,
                                  fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                      ),
                    ),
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

class _FilterPill extends StatelessWidget {
  final String label;
  final bool active;
  final Color activeBg;
  final Color inactiveBg;
  final Color inactiveFg;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.active,
    required this.activeBg,
    required this.inactiveBg,
    required this.inactiveFg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        decoration: BoxDecoration(
          color: active ? activeBg : inactiveBg,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
            color: active ? Colors.white : inactiveFg,
          ),
        ),
      ),
    );
  }
}

class _StatCol extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _StatCol(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
              fontWeight: FontWeight.w800, fontSize: 13.5, color: color),
        ),
      ],
    );
  }
}
