import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/format.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../widgets/ui_kit.dart';
import '../transaction/txn_detail_screen.dart';
import '../transaction/txn_form_screen.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final _repo = Repository.instance;

  DateTime _focusedDay = dayStart(DateTime.now());
  DateTime _selectedDay = dayStart(DateTime.now());
  Map<DateTime, List<Txn>> _byDay = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    AppState.instance.addListener(_loadMonth);
    _loadMonth();
  }

  @override
  void dispose() {
    AppState.instance.removeListener(_loadMonth);
    super.dispose();
  }

  Future<void> _loadMonth() async {
    final start = DateTime(_focusedDay.year, _focusedDay.month, 1);
    final end = DateTime(_focusedDay.year, _focusedDay.month + 1, 1);
    final list = await _repo.transactions(start: start, end: end);
    final map = <DateTime, List<Txn>>{};
    for (final t in list) {
      final k = dayStart(t.date);
      map.putIfAbsent(k, () => []).add(t);
    }
    if (!mounted) return;
    setState(() {
      _byDay = map;
      _loading = false;
    });
  }

  List<Txn> _eventsFor(DateTime day) => _byDay[dayStart(day)] ?? const [];

  Future<void> _addForSelectedDay() async {
    final now = DateTime.now();
    final dt = DateTime(_selectedDay.year, _selectedDay.month, _selectedDay.day,
        now.hour, now.minute);
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TxnFormScreen(initialDate: dt)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final selectedTxns = _eventsFor(_selectedDay);
    final totals = Totals.of(selectedTxns);

    return SoftBlueHeaderBackground(
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
          children: [
            Row(
              children: [
                const Text(
                  'Kalender',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                CircleIconButton(
                  icon: Icons.today_rounded,
                  onTap: () {
                    final today = dayStart(DateTime.now());
                    setState(() {
                      _focusedDay = today;
                      _selectedDay = today;
                    });
                    _loadMonth();
                  },
                ),
                const SizedBox(width: 8),
                CircleIconButton(
                  icon: Icons.add_rounded,
                  onTap: _addForSelectedDay,
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Kartu Kalender Bulanan (mulai hari Senin)
            SoftCard(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
              child: TableCalendar<Txn>(
                locale: 'id_ID',
                firstDay: DateTime(2015, 1, 1),
                lastDay: DateTime(2100, 12, 31),
                focusedDay: _focusedDay,
                startingDayOfWeek: StartingDayOfWeek.monday,
                selectedDayPredicate: (d) => sameDay(d, _selectedDay),
                eventLoader: _eventsFor,
                headerStyle: const HeaderStyle(
                  formatButtonVisible: false,
                  titleCentered: true,
                  titleTextStyle:
                      TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
                calendarStyle: CalendarStyle(
                  outsideDaysVisible: false,
                  todayDecoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                  ),
                  todayTextStyle: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                  selectedDecoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  selectedTextStyle: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                calendarBuilders: CalendarBuilders(
                  markerBuilder: (context, day, events) {
                    if (events.isEmpty) return null;
                    final hasIncome = events.any((e) => e.isIncome);
                    final hasExpense = events.any((e) => !e.isIncome);
                    return Positioned(
                      bottom: 5,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (hasIncome)
                            Container(
                              width: 5.5,
                              height: 5.5,
                              margin: const EdgeInsets.symmetric(horizontal: 1.5),
                              decoration: const BoxDecoration(
                                color: AppColors.income,
                                shape: BoxShape.circle,
                              ),
                            ),
                          if (hasExpense)
                            Container(
                              width: 5.5,
                              height: 5.5,
                              margin: const EdgeInsets.symmetric(horizontal: 1.5),
                              decoration: const BoxDecoration(
                                color: AppColors.expense,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
                onDaySelected: (selected, focused) {
                  setState(() {
                    _selectedDay = dayStart(selected);
                    _focusedDay = dayStart(focused);
                  });
                },
                onDayLongPressed: (selected, focused) {
                  setState(() {
                    _selectedDay = dayStart(selected);
                    _focusedDay = dayStart(focused);
                  });
                  _addForSelectedDay();
                },
                onPageChanged: (focused) {
                  _focusedDay = dayStart(focused);
                  _loadMonth();
                },
              ),
            ),
            const SizedBox(height: 16),

            // Ringkasan & daftar transaksi tanggal terpilih
            SoftCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          fmtDateLong(_selectedDay),
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                      ),
                      Text(
                        '${selectedTxns.length} catatan',
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _DaySummaryPill(
                          label: 'Masuk',
                          amount: rupiah(totals.income),
                          bgColor: dark
                              ? AppColors.income.withValues(alpha: 0.22)
                              : AppColors.incomePastel,
                          fgColor: AppColors.income,
                          icon: Icons.south_west_rounded,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _DaySummaryPill(
                          label: 'Keluar',
                          amount: rupiah(totals.expense),
                          bgColor: dark
                              ? AppColors.expense.withValues(alpha: 0.22)
                              : AppColors.expensePastel,
                          fgColor: AppColors.expense,
                          icon: Icons.north_east_rounded,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            if (_loading)
              const Center(
                  child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(),
              ))
            else if (selectedTxns.isEmpty)
              SoftCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Text(
                      'Tidak ada transaksi pada tanggal ini',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    FilledButton.tonalIcon(
                      onPressed: _addForSelectedDay,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Catat di tanggal ini'),
                    ),
                  ],
                ),
              )
            else
              ...selectedTxns.map(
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
    );
  }
}

class _DaySummaryPill extends StatelessWidget {
  final String label;
  final String amount;
  final Color bgColor;
  final Color fgColor;
  final IconData icon;

  const _DaySummaryPill({
    required this.label,
    required this.amount,
    required this.bgColor,
    required this.fgColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 15, color: fgColor),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: fgColor)),
                Text(
                  amount,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: fgColor),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
