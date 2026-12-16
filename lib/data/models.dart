enum TxType { income, expense }

extension TxTypeX on TxType {
  bool get isIncome => this == TxType.income;
  String get label => isIncome ? 'Terima' : 'Bayar';
  String get labelLong => isIncome ? 'Pemasukan' : 'Pengeluaran';
  static TxType parse(String s) =>
      s == 'income' ? TxType.income : TxType.expense;
}

enum BillFrequency { weekly, monthly, yearly }

extension BillFrequencyX on BillFrequency {
  String get label => const ['Mingguan', 'Bulanan', 'Tahunan'][index];
  static BillFrequency parse(String s) => BillFrequency.values.firstWhere(
        (e) => e.name == s,
        orElse: () => BillFrequency.monthly,
      );
  DateTime nextDate(DateTime from) {
    switch (this) {
      case BillFrequency.weekly:
        return DateTime(from.year, from.month, from.day + 7);
      case BillFrequency.monthly:
        return DateTime(from.year, from.month + 1, from.day);
      case BillFrequency.yearly:
        return DateTime(from.year + 1, from.month, from.day);
    }
  }
}

enum DebtKind { hutang, piutang }

extension DebtKindX on DebtKind {
  String get label => this == DebtKind.hutang ? 'Hutang' : 'Piutang';
  static DebtKind parse(String s) =>
      s == 'piutang' ? DebtKind.piutang : DebtKind.hutang;
}

class Category {
  final int? id;
  final String name;
  final TxType type;
  final String icon;
  final int color;
  final bool isDefault;
  final bool isSystem;

  const Category({
    this.id,
    required this.name,
    required this.type,
    required this.icon,
    required this.color,
    this.isDefault = false,
    this.isSystem = false,
  });

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'type': type.name,
        'icon': icon,
        'color': color,
        'is_default': isDefault ? 1 : 0,
        'is_system': isSystem ? 1 : 0,
      };

  factory Category.fromMap(Map<String, Object?> m) => Category(
        id: m['id'] as int,
        name: m['name'] as String,
        type: TxTypeX.parse(m['type'] as String),
        icon: m['icon'] as String,
        color: m['color'] as int,
        isDefault: (m['is_default'] as int) == 1,
        isSystem: ((m['is_system'] as int?) ?? 0) == 1,
      );
}

class PaymentMethod {
  final int? id;
  final String name;
  final String icon;
  final bool isActive;

  const PaymentMethod({
    this.id,
    required this.name,
    required this.icon,
    this.isActive = true,
  });

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'icon': icon,
        'is_active': isActive ? 1 : 0,
      };

  factory PaymentMethod.fromMap(Map<String, Object?> m) => PaymentMethod(
        id: m['id'] as int,
        name: m['name'] as String,
        icon: m['icon'] as String,
        isActive: (m['is_active'] as int) == 1,
      );
}

class Txn {
  final int? id;
  final TxType type;
  final int amount;
  final int categoryId;
  final int? paymentMethodId;
  final int? recurringBillId;
  final int? debtId;
  final DateTime date;
  final String note;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Kolom hasil JOIN
  final String categoryName;
  final String categoryIcon;
  final int categoryColor;
  final String paymentMethodName;
  final int attachmentCount;

  Txn({
    this.id,
    required this.type,
    required this.amount,
    required this.categoryId,
    this.paymentMethodId,
    this.recurringBillId,
    this.debtId,
    required this.date,
    this.note = '',
    DateTime? createdAt,
    DateTime? updatedAt,
    this.categoryName = '',
    this.categoryIcon = '',
    this.categoryColor = 0xFF64748B,
    this.paymentMethodName = '',
    this.attachmentCount = 0,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  bool get isIncome => type == TxType.income;
  int get signedAmount => isIncome ? amount : -amount;

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'type': type.name,
        'amount': amount,
        'category_id': categoryId,
        'payment_method_id': paymentMethodId,
        'recurring_bill_id': recurringBillId,
        'debt_id': debtId,
        'date': date.millisecondsSinceEpoch,
        'note': note,
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
      };

  factory Txn.fromMap(Map<String, Object?> m) => Txn(
        id: m['id'] as int,
        type: TxTypeX.parse(m['type'] as String),
        amount: m['amount'] as int,
        categoryId: m['category_id'] as int,
        paymentMethodId: m['payment_method_id'] as int?,
        recurringBillId: m['recurring_bill_id'] as int?,
        debtId: m['debt_id'] as int?,
        date: DateTime.fromMillisecondsSinceEpoch(m['date'] as int),
        note: (m['note'] as String?) ?? '',
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(m['updated_at'] as int),
        categoryName: (m['c_name'] as String?) ?? '-',
        categoryIcon: (m['c_icon'] as String?) ?? '',
        categoryColor: (m['c_color'] as int?) ?? 0xFF64748B,
        paymentMethodName: (m['pm_name'] as String?) ?? '',
        attachmentCount: (m['att_count'] as int?) ?? 0,
      );
}

class Attachment {
  final int? id;
  final int transactionId;
  final String filePath;
  final DateTime createdAt;

  Attachment({
    this.id,
    required this.transactionId,
    required this.filePath,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory Attachment.fromMap(Map<String, Object?> m) => Attachment(
        id: m['id'] as int,
        transactionId: m['transaction_id'] as int,
        filePath: m['file_path'] as String,
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
      );
}

class Budget {
  final int? id;
  final int categoryId;
  final int amount;
  final bool isActive;
  final String categoryName;
  final String categoryIcon;
  final int categoryColor;
  final int spent;

  const Budget({
    this.id,
    required this.categoryId,
    required this.amount,
    this.isActive = true,
    this.categoryName = '',
    this.categoryIcon = '',
    this.categoryColor = 0xFF3B82F6,
    this.spent = 0,
  });

  double get ratio => amount <= 0 ? 0 : spent / amount;
  int get remaining => amount - spent;

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'category_id': categoryId,
        'amount': amount,
        'is_active': isActive ? 1 : 0,
      };

  factory Budget.fromMap(Map<String, Object?> m, {int spent = 0}) => Budget(
        id: m['id'] as int,
        categoryId: m['category_id'] as int,
        amount: m['amount'] as int,
        isActive: (m['is_active'] as int) == 1,
        categoryName: (m['c_name'] as String?) ?? '',
        categoryIcon: (m['c_icon'] as String?) ?? '',
        categoryColor: (m['c_color'] as int?) ?? 0xFF3B82F6,
        spent: spent,
      );
}

class RecurringBill {
  final int? id;
  final String name;
  final int amount;
  final int categoryId;
  final int? paymentMethodId;
  final BillFrequency frequency;
  final DateTime nextDueDate;
  final int remindDaysBefore;
  final bool isActive;
  final String categoryName;
  final String categoryIcon;
  final int categoryColor;
  final String paymentMethodName;

  const RecurringBill({
    this.id,
    required this.name,
    required this.amount,
    required this.categoryId,
    this.paymentMethodId,
    required this.frequency,
    required this.nextDueDate,
    this.remindDaysBefore = 3,
    this.isActive = true,
    this.categoryName = '',
    this.categoryIcon = '',
    this.categoryColor = 0xFF3B82F6,
    this.paymentMethodName = '',
  });

  int get daysLeft {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(nextDueDate.year, nextDueDate.month, nextDueDate.day);
    return due.difference(today).inDays;
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'amount': amount,
        'category_id': categoryId,
        'payment_method_id': paymentMethodId,
        'frequency': frequency.name,
        'next_due_date': nextDueDate.millisecondsSinceEpoch,
        'remind_days_before': remindDaysBefore,
        'is_active': isActive ? 1 : 0,
      };

  factory RecurringBill.fromMap(Map<String, Object?> m) => RecurringBill(
        id: m['id'] as int,
        name: m['name'] as String,
        amount: m['amount'] as int,
        categoryId: m['category_id'] as int,
        paymentMethodId: m['payment_method_id'] as int?,
        frequency: BillFrequencyX.parse(m['frequency'] as String),
        nextDueDate:
            DateTime.fromMillisecondsSinceEpoch(m['next_due_date'] as int),
        remindDaysBefore: (m['remind_days_before'] as int?) ?? 3,
        isActive: (m['is_active'] as int) == 1,
        categoryName: (m['c_name'] as String?) ?? '',
        categoryIcon: (m['c_icon'] as String?) ?? '',
        categoryColor: (m['c_color'] as int?) ?? 0xFF3B82F6,
        paymentMethodName: (m['pm_name'] as String?) ?? '',
      );
}

class Debt {
  final int? id;
  final DebtKind kind;
  final String person;
  final int amount;
  final DateTime date;
  final DateTime? dueDate;
  final String note;
  final bool isPaid;
  final int paidAmount;

  const Debt({
    this.id,
    required this.kind,
    required this.person,
    required this.amount,
    required this.date,
    this.dueDate,
    this.note = '',
    this.isPaid = false,
    this.paidAmount = 0,
  });

  int get remaining => (amount - paidAmount).clamp(0, amount);
  double get progress => amount <= 0 ? 1 : (paidAmount / amount).clamp(0, 1);

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'kind': kind.name,
        'person': person,
        'amount': amount,
        'date': date.millisecondsSinceEpoch,
        'due_date': dueDate?.millisecondsSinceEpoch,
        'note': note,
        'status': isPaid ? 'paid' : 'open',
      };

  factory Debt.fromMap(Map<String, Object?> m, {int paidAmount = 0}) => Debt(
        id: m['id'] as int,
        kind: DebtKindX.parse(m['kind'] as String),
        person: m['person'] as String,
        amount: m['amount'] as int,
        date: DateTime.fromMillisecondsSinceEpoch(m['date'] as int),
        dueDate: m['due_date'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(m['due_date'] as int),
        note: (m['note'] as String?) ?? '',
        isPaid: (m['status'] as String) == 'paid',
        paidAmount: paidAmount,
      );
}

class Totals {
  final int income;
  final int expense;
  const Totals(this.income, this.expense);
  int get net => income - expense;

  static Totals of(Iterable<Txn> list) {
    var i = 0, e = 0;
    for (final t in list) {
      if (t.isIncome) {
        i += t.amount;
      } else {
        e += t.amount;
      }
    }
    return Totals(i, e);
  }
}

class CategorySummary {
  final String name;
  final String icon;
  final int color;
  final TxType type;
  final int total;
  final int count;
  const CategorySummary(
      this.name, this.icon, this.color, this.type, this.total, this.count);

  static List<CategorySummary> of(Iterable<Txn> list) {
    final map = <int, List<Txn>>{};
    for (final t in list) {
      map.putIfAbsent(t.categoryId, () => []).add(t);
    }
    final res = map.values.map((l) {
      final f = l.first;
      return CategorySummary(f.categoryName, f.categoryIcon, f.categoryColor,
          f.type, l.fold(0, (s, t) => s + t.amount), l.length);
    }).toList()
      ..sort((a, b) => b.total.compareTo(a.total));
    return res;
  }
}

class MethodSummary {
  final String name;
  final int income;
  final int expense;
  const MethodSummary(this.name, this.income, this.expense);

  static List<MethodSummary> of(Iterable<Txn> list) {
    final map = <String, List<int>>{};
    for (final t in list) {
      final k = t.paymentMethodName.isEmpty ? 'Lainnya' : t.paymentMethodName;
      final pair = map.putIfAbsent(k, () => [0, 0]);
      if (t.isIncome) {
        pair[0] += t.amount;
      } else {
        pair[1] += t.amount;
      }
    }
    final res = map.entries
        .map((e) => MethodSummary(e.key, e.value[0], e.value[1]))
        .toList()
      ..sort((a, b) => (b.income + b.expense).compareTo(a.income + a.expense));
    return res;
  }
}
