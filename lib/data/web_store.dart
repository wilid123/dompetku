import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'database.dart';
import 'models.dart';

/// Penyimpanan offline persisten untuk Web (localStorage via SharedPreferences).
/// Strukturnya mencerminkan tabel SQLite agar perilaku identik dengan versi mobile.
class WebStore {
  WebStore._();
  static final WebStore instance = WebStore._();

  static const _kStoreKey = 'dompetku_web_db_v1';

  bool _loaded = false;
  int _nextId = 100;

  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _methods = [];
  List<Map<String, dynamic>> _txns = [];
  List<Map<String, dynamic>> _attachments = [];
  List<Map<String, dynamic>> _budgets = [];
  List<Map<String, dynamic>> _bills = [];
  List<Map<String, dynamic>> _debts = [];

  Future<void> _ensureLoaded() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kStoreKey);
    if (raw != null && raw.isNotEmpty) {
      _loadFromJson(raw);
      // Terapkan migrasi warna semantik sekali untuk kategori bawaan
      if (prefs.getInt('dompetku_web_schema') != 2) {
        for (final c in _categories) {
          if (c['is_default'] == 1) {
            final newColor = AppDatabase.kSemanticDefaultColors[c['name']];
            if (newColor != null) c['color'] = newColor;
          }
        }
        await prefs.setInt('dompetku_web_schema', 2);
        await _persist();
      }
    } else {
      _seedDefaults();
      await prefs.setInt('dompetku_web_schema', 2);
      await _persist();
    }
    _loaded = true;
  }

  void _loadFromJson(String raw) {
    final data = jsonDecode(raw) as Map<String, dynamic>;
    _nextId = (data['nextId'] as int?) ?? 100;
    _categories = _asList(data['categories']);
    _methods = _asList(data['methods']);
    _txns = _asList(data['txns']);
    _attachments = _asList(data['attachments']);
    _budgets = _asList(data['budgets']);
    _bills = _asList(data['bills']);
    _debts = _asList(data['debts']);
  }

  List<Map<String, dynamic>> _asList(Object? v) =>
      v is List ? v.map((e) => Map<String, dynamic>.from(e as Map)).toList() : [];

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(_kStoreKey, exportJson())) {
      throw StateError('Penyimpanan browser gagal.');
    }
  }

  String exportJson() => jsonEncode({
        'nextId': _nextId,
        'categories': _categories,
        'methods': _methods,
        'txns': _txns,
        'attachments': _attachments,
        'budgets': _budgets,
        'bills': _bills,
        'debts': _debts,
      });

  Future<void> importJson(String raw) async {
    _loadFromJson(raw);
    _loaded = true;
    await _persist();
  }

  int _id() => ++_nextId;

  void _seedDefaults() {
    var cid = 1;
    final defaultCats = [
      Category(id: cid++, name: 'Gaji', type: TxType.income, icon: 'salary', color: 0xFF16A34A, isDefault: true),
      Category(id: cid++, name: 'Bonus', type: TxType.income, icon: 'bonus', color: 0xFFD97706, isDefault: true),
      Category(id: cid++, name: 'Penjualan', type: TxType.income, icon: 'sales', color: 0xFF0284C7, isDefault: true),
      Category(id: cid++, name: 'Transfer Masuk', type: TxType.income, icon: 'transfer_in', color: 0xFF0D9488, isDefault: true),
      Category(id: cid++, name: 'Lainnya', type: TxType.income, icon: 'other_in', color: 0xFF64748B, isDefault: true),
      Category(id: cid++, name: 'Makan & Minum', type: TxType.expense, icon: 'food', color: 0xFFEA580C, isDefault: true),
      Category(id: cid++, name: 'Transportasi', type: TxType.expense, icon: 'transport', color: 0xFF2563EB, isDefault: true),
      Category(id: cid++, name: 'Belanja', type: TxType.expense, icon: 'shopping', color: 0xFFDB2777, isDefault: true),
      Category(id: cid++, name: 'Tagihan', type: TxType.expense, icon: 'bill', color: 0xFFDC2626, isDefault: true),
      Category(id: cid++, name: 'Listrik', type: TxType.expense, icon: 'electric', color: 0xFFEAB308, isDefault: true),
      Category(id: cid++, name: 'Internet & Pulsa', type: TxType.expense, icon: 'wifi', color: 0xFF0891B2, isDefault: true),
      Category(id: cid++, name: 'Kesehatan', type: TxType.expense, icon: 'health', color: 0xFFE11D48, isDefault: true),
      Category(id: cid++, name: 'Hiburan', type: TxType.expense, icon: 'fun', color: 0xFF7C3AED, isDefault: true),
      Category(id: cid++, name: 'Pendidikan', type: TxType.expense, icon: 'education', color: 0xFF4338CA, isDefault: true),
      Category(id: cid++, name: 'Lainnya', type: TxType.expense, icon: 'other_out', color: 0xFF64748B, isDefault: true),
      Category(id: cid++, name: 'Pinjaman Diterima', type: TxType.income, icon: 'debt', color: 0xFF14B8A6, isDefault: true, isSystem: true),
      Category(id: cid++, name: 'Terima Piutang', type: TxType.income, icon: 'debt', color: 0xFF22C55E, isDefault: true, isSystem: true),
      Category(id: cid++, name: 'Bayar Hutang', type: TxType.expense, icon: 'debt', color: 0xFFEF4444, isDefault: true, isSystem: true),
      Category(id: cid++, name: 'Memberi Pinjaman', type: TxType.expense, icon: 'debt', color: 0xFFF97316, isDefault: true, isSystem: true),
    ];
    _categories = defaultCats.map((c) => Map<String, dynamic>.from(c.toMap())).toList();

    var mid = 1;
    final defaultMethods = [
      PaymentMethod(id: mid++, name: 'Tunai', icon: 'cash'),
      PaymentMethod(id: mid++, name: 'Transfer', icon: 'bank'),
      PaymentMethod(id: mid++, name: 'QRIS', icon: 'qris'),
      PaymentMethod(id: mid++, name: 'E-Wallet', icon: 'ewallet'),
      PaymentMethod(id: mid++, name: 'Kartu', icon: 'card'),
    ];
    _methods = defaultMethods.map((m) => Map<String, dynamic>.from(m.toMap())).toList();
    _nextId = 100;
  }

  Map<String, dynamic>? _findById(List<Map<String, dynamic>> list, int? id) {
    if (id == null) return null;
    for (final m in list) {
      if (m['id'] == id) return m;
    }
    return null;
  }

  Txn _hydrateTxn(Map<String, dynamic> row) {
    final c = _findById(_categories, row['category_id'] as int?);
    final pm = _findById(_methods, row['payment_method_id'] as int?);
    final attCount = _attachments.where((a) => a['transaction_id'] == row['id']).length;
    return Txn.fromMap({
      ...row,
      'c_name': c?['name'] ?? '-',
      'c_icon': c?['icon'] ?? '',
      'c_color': c?['color'] ?? 0xFF64748B,
      'pm_name': pm?['name'] ?? '',
      'att_count': attCount,
    });
  }

  // ---------------- Kategori ----------------
  Future<List<Category>> categories({TxType? type, bool includeSystem = false}) async {
    await _ensureLoaded();
    return _categories
        .map(Category.fromMap)
        .where((c) =>
            (type == null || c.type == type) && (includeSystem || !c.isSystem))
        .toList();
  }

  Future<Category?> categoryByName(String name) async {
    await _ensureLoaded();
    for (final m in _categories) {
      if (m['name'] == name) return Category.fromMap(m);
    }
    return null;
  }

  Future<int> saveCategory(Category c) async {
    await _ensureLoaded();
    if (c.id == null) {
      final id = _id();
      _categories.add({...c.toMap(), 'id': id});
      await _persist();
      return id;
    }
    final idx = _categories.indexWhere((m) => m['id'] == c.id);
    if (idx >= 0) _categories[idx] = Map<String, dynamic>.from(c.toMap());
    await _persist();
    return c.id!;
  }

  Future<bool> deleteCategory(int id) async {
    await _ensureLoaded();
    if (_txns.any((t) => t['category_id'] == id)) return false;
    _categories.removeWhere((m) => m['id'] == id);
    await _persist();
    return true;
  }

  // ---------------- Metode Pembayaran ----------------
  Future<List<PaymentMethod>> paymentMethods({bool onlyActive = true}) async {
    await _ensureLoaded();
    return _methods
        .map(PaymentMethod.fromMap)
        .where((m) => !onlyActive || m.isActive)
        .toList();
  }

  Future<int> savePaymentMethod(PaymentMethod pm) async {
    await _ensureLoaded();
    if (pm.id == null) {
      final id = _id();
      _methods.add({...pm.toMap(), 'id': id});
      await _persist();
      return id;
    }
    final idx = _methods.indexWhere((m) => m['id'] == pm.id);
    if (idx >= 0) _methods[idx] = Map<String, dynamic>.from(pm.toMap());
    await _persist();
    return pm.id!;
  }

  Future<bool> deletePaymentMethod(int id) async {
    await _ensureLoaded();
    if (_txns.any((t) => t['payment_method_id'] == id)) return false;
    _methods.removeWhere((m) => m['id'] == id);
    await _persist();
    return true;
  }

  // ---------------- Transaksi ----------------
  Future<Iterable<String>> transactionNotes(TxType type) async {
    await _ensureLoaded();
    final rows = _txns.where((row) => row['type'] == type.name).toList()
      ..sort((a, b) {
        final recent = (b['updated_at'] as int).compareTo(a['updated_at'] as int);
        return recent != 0 ? recent : (b['id'] as int).compareTo(a['id'] as int);
      });
    return rows.map((row) => row['note'] as String? ?? '');
  }

  Future<List<Txn>> transactions({
    DateTime? start,
    DateTime? end,
    TxType? type,
    int? categoryId,
    int? paymentMethodId,
    bool includeDebt = true,
    String? search,
    int? limit,
  }) async {
    await _ensureLoaded();
    final q = search?.trim().toLowerCase() ?? '';
    var list = _txns.map(_hydrateTxn).where((t) {
      if (start != null && t.date.isBefore(start)) return false;
      if (end != null && !t.date.isBefore(end)) return false;
      if (type != null && t.type != type) return false;
      if (categoryId != null && t.categoryId != categoryId) return false;
      if (paymentMethodId != null && t.paymentMethodId != paymentMethodId) {
        return false;
      }
      if (!includeDebt && t.debtId != null) return false;
      if (q.isNotEmpty) {
        final hay = '${t.note} ${t.categoryName} ${t.paymentMethodName}'.toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();
    list.sort((a, b) {
      final cmp = b.date.compareTo(a.date);
      return cmp != 0 ? cmp : (b.id ?? 0).compareTo(a.id ?? 0);
    });
    if (limit != null && list.length > limit) list = list.sublist(0, limit);
    return list;
  }

  Future<Txn?> transaction(int id) async {
    await _ensureLoaded();
    final row = _findById(_txns, id);
    return row == null ? null : _hydrateTxn(row);
  }

  Future<Totals> allTimeTotals() async {
    await _ensureLoaded();
    var inc = 0, exp = 0;
    for (final t in _txns) {
      final amt = t['amount'] as int;
      if (t['type'] == 'income') {
        inc += amt;
      } else {
        exp += amt;
      }
    }
    return Totals(inc, exp);
  }

  Future<List<Attachment>> attachments(int txnId) async {
    await _ensureLoaded();
    return _attachments
        .where((a) => a['transaction_id'] == txnId)
        .map(Attachment.fromMap)
        .toList();
  }

  Future<int> saveTransaction(Txn t, List<String> photoPaths) async {
    await _ensureLoaded();
    final oldTxns = List.of(_txns);
    final oldAttachments = List.of(_attachments);
    final now = DateTime.now().millisecondsSinceEpoch;
    late int id;
    final map = Map<String, dynamic>.from(t.toMap())..['updated_at'] = now;
    if (t.id == null) {
      id = _id();
      map['id'] = id;
      _txns.add(map);
    } else {
      id = t.id!;
      final idx = _txns.indexWhere((r) => r['id'] == id);
      if (idx >= 0) _txns[idx] = map;
      _attachments.removeWhere((a) => a['transaction_id'] == id);
    }
    for (final fp in photoPaths) {
      _attachments.add({
        'id': _id(),
        'transaction_id': id,
        'file_path': fp,
        'created_at': now,
      });
    }
    try {
      await _persist();
    } catch (_) {
      _txns = oldTxns;
      _attachments = oldAttachments;
      rethrow;
    }
    return id;
  }

  Future<void> deleteTransaction(int id) async {
    await _ensureLoaded();
    _txns.removeWhere((t) => t['id'] == id);
    _attachments.removeWhere((a) => a['transaction_id'] == id);
    await _persist();
  }

  // ---------------- Anggaran ----------------
  Future<List<Budget>> budgetsForMonth(DateTime month) async {
    await _ensureLoaded();
    final start = DateTime(month.year, month.month, 1).millisecondsSinceEpoch;
    final end = DateTime(month.year, month.month + 1, 1).millisecondsSinceEpoch;
    return _budgets.where((b) => b['is_active'] == 1).map((b) {
      final cid = b['category_id'] as int;
      final c = _findById(_categories, cid);
      final spent = _txns
          .where((t) =>
              t['category_id'] == cid &&
              t['type'] == 'expense' &&
              (t['date'] as int) >= start &&
              (t['date'] as int) < end)
          .fold<int>(0, (s, t) => s + (t['amount'] as int));
      return Budget.fromMap({
        ...b,
        'c_name': c?['name'] ?? '',
        'c_icon': c?['icon'] ?? '',
        'c_color': c?['color'] ?? 0xFF3B82F6,
      }, spent: spent);
    }).toList();
  }

  Future<void> saveBudget(int categoryId, int amount) async {
    await _ensureLoaded();
    final idx = _budgets.indexWhere((b) => b['category_id'] == categoryId);
    if (idx >= 0) {
      _budgets[idx]['amount'] = amount;
      _budgets[idx]['is_active'] = 1;
    } else {
      _budgets.add({
        'id': _id(),
        'category_id': categoryId,
        'amount': amount,
        'is_active': 1,
      });
    }
    await _persist();
  }

  Future<void> deleteBudget(int id) async {
    await _ensureLoaded();
    _budgets.removeWhere((b) => b['id'] == id);
    await _persist();
  }

  // ---------------- Tagihan Rutin ----------------
  Future<List<RecurringBill>> recurringBills() async {
    await _ensureLoaded();
    final list = _bills.where((b) => b['is_active'] == 1).map((b) {
      final c = _findById(_categories, b['category_id'] as int?);
      final pm = _findById(_methods, b['payment_method_id'] as int?);
      return RecurringBill.fromMap({
        ...b,
        'c_name': c?['name'] ?? '',
        'c_icon': c?['icon'] ?? '',
        'c_color': c?['color'] ?? 0xFF3B82F6,
        'pm_name': pm?['name'] ?? '',
      });
    }).toList()
      ..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
    return list;
  }

  Future<int> saveRecurringBill(RecurringBill b) async {
    await _ensureLoaded();
    final map = Map<String, dynamic>.from(b.toMap());
    if (b.id == null) {
      final id = _id();
      map['id'] = id;
      _bills.add(map);
      await _persist();
      return id;
    }
    final idx = _bills.indexWhere((r) => r['id'] == b.id);
    if (idx >= 0) _bills[idx] = map;
    await _persist();
    return b.id!;
  }

  Future<void> advanceRecurringBill(RecurringBill b) async {
    await _ensureLoaded();
    final idx = _bills.indexWhere((r) => r['id'] == b.id);
    if (idx >= 0) {
      _bills[idx]['next_due_date'] =
          b.frequency.nextDate(b.nextDueDate).millisecondsSinceEpoch;
      await _persist();
    }
  }

  Future<void> deleteRecurringBill(int id) async {
    await _ensureLoaded();
    _bills.removeWhere((r) => r['id'] == id);
    await _persist();
  }

  // ---------------- Hutang & Piutang ----------------
  Future<List<Debt>> debts() async {
    await _ensureLoaded();
    final list = _debts.map((r) {
      final id = r['id'] as int;
      final kind = DebtKindX.parse(r['kind'] as String);
      final payType = kind == DebtKind.hutang ? 'expense' : 'income';
      final paid = _txns
          .where((t) => t['debt_id'] == id && t['type'] == payType)
          .fold<int>(0, (s, t) => s + (t['amount'] as int));
      return Debt.fromMap(r, paidAmount: paid);
    }).toList()
      ..sort((a, b) {
        if (a.isPaid != b.isPaid) return a.isPaid ? 1 : -1;
        return (b.id ?? 0).compareTo(a.id ?? 0);
      });
    return list;
  }

  Future<int> createDebt(Debt d,
      {required bool recordToBalance, int? paymentMethodId}) async {
    await _ensureLoaded();
    final id = _id();
    _debts.add({...d.toMap(), 'id': id});
    if (recordToBalance) {
      final catName =
          d.kind == DebtKind.hutang ? 'Pinjaman Diterima' : 'Memberi Pinjaman';
      final cat = await categoryByName(catName);
      if (cat != null) {
        await saveTransaction(
          Txn(
            type: d.kind == DebtKind.hutang ? TxType.income : TxType.expense,
            amount: d.amount,
            categoryId: cat.id!,
            paymentMethodId: paymentMethodId,
            debtId: id,
            date: d.date,
            note:
                '${d.kind.label}: ${d.person}${d.note.isEmpty ? '' : ' (${d.note})'}',
          ),
          const [],
        );
      }
    }
    await _persist();
    return id;
  }

  Future<void> recordDebtPayment(
    Debt d,
    int amount, {
    int? paymentMethodId,
    String note = '',
  }) async {
    await _ensureLoaded();
    final catName =
        d.kind == DebtKind.hutang ? 'Bayar Hutang' : 'Terima Piutang';
    final cat = await categoryByName(catName);
    if (cat == null) return;
    await saveTransaction(
      Txn(
        type: d.kind == DebtKind.hutang ? TxType.expense : TxType.income,
        amount: amount,
        categoryId: cat.id!,
        paymentMethodId: paymentMethodId,
        debtId: d.id,
        date: DateTime.now(),
        note: note.isEmpty ? 'Cicilan ${d.kind.label} - ${d.person}' : note,
      ),
      const [],
    );
    if (d.paidAmount + amount >= d.amount) {
      final idx = _debts.indexWhere((r) => r['id'] == d.id);
      if (idx >= 0) {
        _debts[idx]['status'] = 'paid';
        await _persist();
      }
    }
  }

  Future<void> deleteDebt(int id) async {
    await _ensureLoaded();
    _debts.removeWhere((r) => r['id'] == id);
    await _persist();
  }
}
