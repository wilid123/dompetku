import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'database.dart';
import 'models.dart';
import 'web_store.dart';

class Repository {
  Repository._();
  static final Repository instance = Repository._();

  final _dbp = AppDatabase.instance;
  final _web = WebStore.instance;

  // ---------------- Kategori ----------------
  Future<List<Category>> categories(
      {TxType? type, bool includeSystem = false}) async {
    if (kIsWeb) {
      return _web.categories(type: type, includeSystem: includeSystem);
    }
    final db = await _dbp.db;
    final where = <String>[];
    final args = <Object?>[];
    if (type != null) {
      where.add('type = ?');
      args.add(type.name);
    }
    if (!includeSystem) {
      where.add('is_system = 0');
    }
    final rows = await db.query(
      'categories',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'is_default DESC, id ASC',
    );
    return rows.map(Category.fromMap).toList();
  }

  Future<Category?> categoryByName(String name) async {
    if (kIsWeb) return _web.categoryByName(name);
    final db = await _dbp.db;
    final rows = await db.query('categories',
        where: 'name = ?', whereArgs: [name], limit: 1);
    return rows.isEmpty ? null : Category.fromMap(rows.first);
  }

  Future<int> saveCategory(Category c) async {
    if (kIsWeb) return _web.saveCategory(c);
    final db = await _dbp.db;
    if (c.id == null) return db.insert('categories', c.toMap());
    await db.update('categories', c.toMap(), where: 'id = ?', whereArgs: [c.id]);
    return c.id!;
  }

  Future<bool> deleteCategory(int id) async {
    if (kIsWeb) return _web.deleteCategory(id);
    final db = await _dbp.db;
    final r = await db.rawQuery(
        'SELECT COUNT(*) AS n FROM transactions WHERE category_id = ?', [id]);
    if (((r.first['n'] as int?) ?? 0) > 0) return false;
    await db.delete('categories', where: 'id = ?', whereArgs: [id]);
    return true;
  }

  // ---------------- Metode Pembayaran ----------------
  Future<List<PaymentMethod>> paymentMethods({bool onlyActive = true}) async {
    if (kIsWeb) return _web.paymentMethods(onlyActive: onlyActive);
    final db = await _dbp.db;
    final rows = await db.query(
      'payment_methods',
      where: onlyActive ? 'is_active = 1' : null,
      orderBy: 'id ASC',
    );
    return rows.map(PaymentMethod.fromMap).toList();
  }

  Future<int> savePaymentMethod(PaymentMethod pm) async {
    if (kIsWeb) return _web.savePaymentMethod(pm);
    final db = await _dbp.db;
    if (pm.id == null) return db.insert('payment_methods', pm.toMap());
    await db.update('payment_methods', pm.toMap(),
        where: 'id = ?', whereArgs: [pm.id]);
    return pm.id!;
  }

  Future<bool> deletePaymentMethod(int id) async {
    if (kIsWeb) return _web.deletePaymentMethod(id);
    final db = await _dbp.db;
    final r = await db.rawQuery(
        'SELECT COUNT(*) AS n FROM transactions WHERE payment_method_id = ?',
        [id]);
    if (((r.first['n'] as int?) ?? 0) > 0) return false;
    await db.delete('payment_methods', where: 'id = ?', whereArgs: [id]);
    return true;
  }

  // ---------------- Transaksi ----------------
  Future<List<String>> transactionNotes(TxType type) async {
    final Iterable<String> notes;
    if (kIsWeb) {
      notes = await _web.transactionNotes(type);
    } else {
      final db = await _dbp.db;
      final rows = await db.query(
        'transactions',
        columns: ['note'],
        where: 'type = ?',
        whereArgs: [type.name],
        orderBy: 'updated_at DESC, id DESC',
      );
      notes = rows.map((row) => row['note'] as String? ?? '');
    }
    final seen = <String>{};
    return [
      for (final note in notes.map((text) => text.trim()))
        if (note.isNotEmpty && seen.add(note.toLowerCase())) note,
    ];
  }

  static const _selectTxn = '''
    SELECT t.*, c.name AS c_name, c.icon AS c_icon, c.color AS c_color,
      pm.name AS pm_name,
      (SELECT COUNT(*) FROM attachments a WHERE a.transaction_id = t.id) AS att_count
    FROM transactions t
    JOIN categories c ON c.id = t.category_id
    LEFT JOIN payment_methods pm ON pm.id = t.payment_method_id
  ''';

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
    if (kIsWeb) {
      return _web.transactions(
        start: start,
        end: end,
        type: type,
        categoryId: categoryId,
        paymentMethodId: paymentMethodId,
        includeDebt: includeDebt,
        search: search,
        limit: limit,
      );
    }
    final db = await _dbp.db;
    final where = <String>[];
    final args = <Object?>[];
    if (start != null) {
      where.add('t.date >= ?');
      args.add(start.millisecondsSinceEpoch);
    }
    if (end != null) {
      where.add('t.date < ?');
      args.add(end.millisecondsSinceEpoch);
    }
    if (type != null) {
      where.add('t.type = ?');
      args.add(type.name);
    }
    if (categoryId != null) {
      where.add('t.category_id = ?');
      args.add(categoryId);
    }
    if (paymentMethodId != null) {
      where.add('t.payment_method_id = ?');
      args.add(paymentMethodId);
    }
    if (!includeDebt) {
      where.add('t.debt_id IS NULL');
    }
    if (search != null && search.trim().isNotEmpty) {
      where.add('(t.note LIKE ? OR c.name LIKE ? OR pm.name LIKE ?)');
      final q = '%${search.trim()}%';
      args.addAll([q, q, q]);
    }
    final sql = StringBuffer(_selectTxn);
    if (where.isNotEmpty) sql.write(' WHERE ${where.join(' AND ')}');
    sql.write(' ORDER BY t.date DESC, t.id DESC');
    if (limit != null) sql.write(' LIMIT $limit');
    final rows = await db.rawQuery(sql.toString(), args);
    return rows.map(Txn.fromMap).toList();
  }

  Future<Txn?> transaction(int id) async {
    if (kIsWeb) return _web.transaction(id);
    final db = await _dbp.db;
    final rows = await db.rawQuery('$_selectTxn WHERE t.id = ?', [id]);
    return rows.isEmpty ? null : Txn.fromMap(rows.first);
  }

  Future<Totals> allTimeTotals() async {
    if (kIsWeb) return _web.allTimeTotals();
    final db = await _dbp.db;
    final rows = await db.rawQuery('''
      SELECT
        COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) AS inc,
        COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS exp
      FROM transactions
    ''');
    return Totals(
        (rows.first['inc'] as int?) ?? 0, (rows.first['exp'] as int?) ?? 0);
  }

  Future<List<Attachment>> attachments(int txnId) async {
    if (kIsWeb) return _web.attachments(txnId);
    final db = await _dbp.db;
    final rows = await db.query('attachments',
        where: 'transaction_id = ?', whereArgs: [txnId], orderBy: 'id ASC');
    return rows.map(Attachment.fromMap).toList();
  }

  Future<int> saveScan(Txn txn, Uint8List? receipt) async {
    if (receipt == null) return saveTransaction(txn, []);
    final jpeg = receipt.first == 0xff;
    if (kIsWeb) {
      final mime = jpeg ? 'image/jpeg' : 'image/png';
      return saveTransaction(txn, [Uri.dataFromBytes(receipt, mimeType: mime).toString()]);
    }
    final dir = await receiptsDir();
    final name = 'scan_${DateTime.now().microsecondsSinceEpoch}.${jpeg ? 'jpg' : 'png'}';
    final file = File(p.join(dir.path, name));
    try {
      await file.writeAsBytes(receipt);
      return await saveTransaction(txn, [file.path]);
    } catch (_) {
      await _deleteFiles([file.path]);
      rethrow;
    }
  }

  Future<int> saveTransaction(Txn t, List<String> photoPaths) async {
    if (kIsWeb) return _web.saveTransaction(t, photoPaths);
    final db = await _dbp.db;
    final dir = await receiptsDir();
    final now = DateTime.now();

    final finalPaths = <String>[];
    for (final path in photoPaths) {
      if (p.isWithin(dir.path, path)) {
        finalPaths.add(path);
      } else {
        final ext = p.extension(path).isEmpty ? '.jpg' : p.extension(path);
        final dest = p.join(dir.path,
            'bukti_${now.microsecondsSinceEpoch}_${finalPaths.length}$ext');
        await File(path).copy(dest);
        finalPaths.add(dest);
      }
    }

    late int id;
    final removedFiles = <String>[];
    await db.transaction((tx) async {
      final map = t.toMap()..['updated_at'] = now.millisecondsSinceEpoch;
      if (t.id == null) {
        id = await tx.insert('transactions', map);
      } else {
        id = t.id!;
        await tx.update('transactions', map, where: 'id = ?', whereArgs: [id]);
        final old = await tx.query('attachments',
            where: 'transaction_id = ?', whereArgs: [id]);
        for (final row in old) {
          final fp = row['file_path'] as String;
          if (!finalPaths.contains(fp)) {
            removedFiles.add(fp);
            await tx.delete('attachments',
                where: 'id = ?', whereArgs: [row['id']]);
          }
        }
      }
      final existing = (await tx.query('attachments',
              columns: ['file_path'],
              where: 'transaction_id = ?',
              whereArgs: [id]))
          .map((r) => r['file_path'] as String)
          .toSet();
      for (final fp in finalPaths) {
        if (!existing.contains(fp)) {
          await tx.insert('attachments', {
            'transaction_id': id,
            'file_path': fp,
            'created_at': now.millisecondsSinceEpoch,
          });
        }
      }
    });
    await _deleteFiles(removedFiles);
    return id;
  }

  Future<void> deleteTransaction(int id) async {
    if (kIsWeb) return _web.deleteTransaction(id);
    final files = (await attachments(id)).map((a) => a.filePath).toList();
    final db = await _dbp.db;
    await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
    await _deleteFiles(files);
  }

  Future<void> _deleteFiles(List<String> paths) async {
    for (final fp in paths) {
      try {
        final f = File(fp);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
  }

  static Future<Directory> receiptsDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, 'bukti'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  // ---------------- Anggaran ----------------
  Future<List<Budget>> budgetsForMonth(DateTime month) async {
    if (kIsWeb) return _web.budgetsForMonth(month);
    final db = await _dbp.db;
    final start = DateTime(month.year, month.month, 1).millisecondsSinceEpoch;
    final end = DateTime(month.year, month.month + 1, 1).millisecondsSinceEpoch;
    final rows = await db.rawQuery('''
      SELECT b.*, c.name AS c_name, c.icon AS c_icon, c.color AS c_color,
        COALESCE((
          SELECT SUM(t.amount) FROM transactions t
          WHERE t.category_id = b.category_id AND t.type = 'expense'
            AND t.date >= ? AND t.date < ?
        ), 0) AS spent
      FROM budgets b
      JOIN categories c ON c.id = b.category_id
      WHERE b.is_active = 1
      ORDER BY b.id ASC
    ''', [start, end]);
    return rows
        .map((r) => Budget.fromMap(r, spent: (r['spent'] as int?) ?? 0))
        .toList();
  }

  Future<Budget?> budgetForCategory(int categoryId, DateTime month) async {
    final list = await budgetsForMonth(month);
    for (final b in list) {
      if (b.categoryId == categoryId) return b;
    }
    return null;
  }

  Future<void> saveBudget(int categoryId, int amount) async {
    if (kIsWeb) return _web.saveBudget(categoryId, amount);
    final db = await _dbp.db;
    final existing = await db.query('budgets',
        where: 'category_id = ?', whereArgs: [categoryId]);
    if (existing.isEmpty) {
      await db.insert('budgets', {
        'category_id': categoryId,
        'amount': amount,
        'is_active': 1,
      });
    } else {
      await db.update(
        'budgets',
        {'amount': amount, 'is_active': 1},
        where: 'category_id = ?',
        whereArgs: [categoryId],
      );
    }
  }

  Future<void> deleteBudget(int id) async {
    if (kIsWeb) return _web.deleteBudget(id);
    final db = await _dbp.db;
    await db.delete('budgets', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------- Tagihan Rutin ----------------
  Future<List<RecurringBill>> recurringBills() async {
    if (kIsWeb) return _web.recurringBills();
    final db = await _dbp.db;
    final rows = await db.rawQuery('''
      SELECT r.*, c.name AS c_name, c.icon AS c_icon, c.color AS c_color,
        pm.name AS pm_name
      FROM recurring_bills r
      JOIN categories c ON c.id = r.category_id
      LEFT JOIN payment_methods pm ON pm.id = r.payment_method_id
      WHERE r.is_active = 1
      ORDER BY r.next_due_date ASC
    ''');
    return rows.map(RecurringBill.fromMap).toList();
  }

  Future<int> saveRecurringBill(RecurringBill b) async {
    if (kIsWeb) return _web.saveRecurringBill(b);
    final db = await _dbp.db;
    if (b.id == null) return db.insert('recurring_bills', b.toMap());
    await db.update('recurring_bills', b.toMap(),
        where: 'id = ?', whereArgs: [b.id]);
    return b.id!;
  }

  Future<void> advanceRecurringBill(RecurringBill b) async {
    if (kIsWeb) return _web.advanceRecurringBill(b);
    final db = await _dbp.db;
    final next = b.frequency.nextDate(b.nextDueDate);
    await db.update(
      'recurring_bills',
      {'next_due_date': next.millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [b.id],
    );
  }

  Future<void> deleteRecurringBill(int id) async {
    if (kIsWeb) return _web.deleteRecurringBill(id);
    final db = await _dbp.db;
    await db.delete('recurring_bills', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------- Hutang & Piutang ----------------
  Future<List<Debt>> debts() async {
    if (kIsWeb) return _web.debts();
    final db = await _dbp.db;
    final rows =
        await db.query('debts', orderBy: 'status ASC, due_date ASC, id DESC');
    final result = <Debt>[];
    for (final r in rows) {
      final id = r['id'] as int;
      final kind = DebtKindX.parse(r['kind'] as String);
      final payType = kind == DebtKind.hutang ? 'expense' : 'income';
      final paidRow = await db.rawQuery(
        'SELECT COALESCE(SUM(amount), 0) AS s FROM transactions WHERE debt_id = ? AND type = ?',
        [id, payType],
      );
      final paid = (paidRow.first['s'] as int?) ?? 0;
      result.add(Debt.fromMap(r, paidAmount: paid));
    }
    return result;
  }

  Future<int> createDebt(Debt d,
      {required bool recordToBalance, int? paymentMethodId}) async {
    if (kIsWeb) {
      return _web.createDebt(d,
          recordToBalance: recordToBalance, paymentMethodId: paymentMethodId);
    }
    final db = await _dbp.db;
    final id = await db.insert('debts', d.toMap());
    if (recordToBalance) {
      final catName =
          d.kind == DebtKind.hutang ? 'Pinjaman Diterima' : 'Memberi Pinjaman';
      final cat = await categoryByName(catName);
      if (cat != null) {
        final tx = Txn(
          type: d.kind == DebtKind.hutang ? TxType.income : TxType.expense,
          amount: d.amount,
          categoryId: cat.id!,
          paymentMethodId: paymentMethodId,
          debtId: id,
          date: d.date,
          note:
              '${d.kind.label}: ${d.person}${d.note.isEmpty ? '' : ' (${d.note})'}',
        );
        await saveTransaction(tx, const []);
      }
    }
    return id;
  }

  Future<void> recordDebtPayment(
    Debt d,
    int amount, {
    int? paymentMethodId,
    String note = '',
  }) async {
    if (kIsWeb) {
      return _web.recordDebtPayment(d, amount,
          paymentMethodId: paymentMethodId, note: note);
    }
    final catName =
        d.kind == DebtKind.hutang ? 'Bayar Hutang' : 'Terima Piutang';
    final cat = await categoryByName(catName);
    if (cat == null) return;
    final tx = Txn(
      type: d.kind == DebtKind.hutang ? TxType.expense : TxType.income,
      amount: amount,
      categoryId: cat.id!,
      paymentMethodId: paymentMethodId,
      debtId: d.id,
      date: DateTime.now(),
      note: note.isEmpty ? 'Cicilan ${d.kind.label} - ${d.person}' : note,
    );
    await saveTransaction(tx, const []);
    if (d.paidAmount + amount >= d.amount) {
      final db = await _dbp.db;
      await db.update('debts', {'status': 'paid'},
          where: 'id = ?', whereArgs: [d.id]);
    }
  }

  Future<void> deleteDebt(int id) async {
    if (kIsWeb) return _web.deleteDebt(id);
    final db = await _dbp.db;
    await db.delete('debts', where: 'id = ?', whereArgs: [id]);
  }
}
