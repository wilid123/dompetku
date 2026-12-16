import 'package:intl/intl.dart';

import 'format.dart';

enum PeriodType { daily, weekly, monthly, yearly }

extension PeriodTypeX on PeriodType {
  String get label => const ['Harian', 'Mingguan', 'Bulanan', 'Tahunan'][index];
}

/// Rentang waktu berdasarkan jenis periode dan tanggal acuan.
/// [start] inklusif, [end] eksklusif. Minggu dimulai hari Senin.
class Period {
  final PeriodType type;
  final DateTime anchor;

  Period(this.type, DateTime anchor) : anchor = dayStart(anchor);

  factory Period.now(PeriodType type) => Period(type, DateTime.now());

  DateTime get start {
    switch (type) {
      case PeriodType.daily:
        return anchor;
      case PeriodType.weekly:
        return DateTime(
            anchor.year, anchor.month, anchor.day - (anchor.weekday - 1));
      case PeriodType.monthly:
        return DateTime(anchor.year, anchor.month, 1);
      case PeriodType.yearly:
        return DateTime(anchor.year, 1, 1);
    }
  }

  DateTime get end {
    final s = start;
    switch (type) {
      case PeriodType.daily:
        return DateTime(s.year, s.month, s.day + 1);
      case PeriodType.weekly:
        return DateTime(s.year, s.month, s.day + 7);
      case PeriodType.monthly:
        return DateTime(s.year, s.month + 1, 1);
      case PeriodType.yearly:
        return DateTime(s.year + 1, 1, 1);
    }
  }

  Period shift(int n) {
    final a = anchor;
    switch (type) {
      case PeriodType.daily:
        return Period(type, DateTime(a.year, a.month, a.day + n));
      case PeriodType.weekly:
        return Period(type, DateTime(a.year, a.month, a.day + 7 * n));
      case PeriodType.monthly:
        return Period(type, DateTime(a.year, a.month + n, 1));
      case PeriodType.yearly:
        return Period(type, DateTime(a.year + n, 1, 1));
    }
  }

  bool get containsToday {
    final now = DateTime.now();
    return !now.isBefore(start) && now.isBefore(end);
  }

  String get label {
    switch (type) {
      case PeriodType.daily:
        return fmtDateDay(anchor);
      case PeriodType.weekly:
        final last = DateTime(end.year, end.month, end.day - 1);
        return '${fmtDateShort(start)} - ${fmtDate(last)}';
      case PeriodType.monthly:
        return fmtMonthYear(anchor);
      case PeriodType.yearly:
        return '${anchor.year}';
    }
  }

  int get bucketCount {
    switch (type) {
      case PeriodType.daily:
        return 24;
      case PeriodType.weekly:
        return 7;
      case PeriodType.monthly:
        return DateTime(start.year, start.month + 1, 0).day;
      case PeriodType.yearly:
        return 12;
    }
  }

  int bucketOf(DateTime d) {
    switch (type) {
      case PeriodType.daily:
        return d.hour;
      case PeriodType.weekly:
        return d.weekday - 1;
      case PeriodType.monthly:
        return d.day - 1;
      case PeriodType.yearly:
        return d.month - 1;
    }
  }

  String bucketLabel(int i) {
    switch (type) {
      case PeriodType.daily:
        return i % 6 == 0 ? '${i.toString().padLeft(2, '0')}:00' : '';
      case PeriodType.weekly:
        return const ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'][i];
      case PeriodType.monthly:
        return (i == 0 || (i + 1) % 5 == 0) ? '${i + 1}' : '';
      case PeriodType.yearly:
        return DateFormat('MMM', 'id_ID')
            .format(DateTime(2000, i + 1))
            .substring(0, 3);
    }
  }
}
