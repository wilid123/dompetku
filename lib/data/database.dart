import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'models.dart';

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  Database? _db;

  Future<Database> get db async => _db ??= await _open();

  Future<String> get path async => p.join(await getDatabasesPath(), 'dompetku.db');

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  Future<Database> _open() async {
    return openDatabase(
      await path,
      version: 2,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          // Perbarui warna kategori bawaan agar lebih sesuai dengan maknanya.
          for (final entry in kSemanticDefaultColors.entries) {
            await db.update(
              'categories',
              {'color': entry.value},
              where: 'name = ? AND is_default = 1',
              whereArgs: [entry.key],
            );
          }
        }
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE categories(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            type TEXT NOT NULL,
            icon TEXT NOT NULL,
            color INTEGER NOT NULL,
            is_default INTEGER NOT NULL DEFAULT 0,
            is_system INTEGER NOT NULL DEFAULT 0
          )''');
        await db.execute('''
          CREATE TABLE payment_methods(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            icon TEXT NOT NULL,
            is_active INTEGER NOT NULL DEFAULT 1
          )''');
        await db.execute('''
          CREATE TABLE recurring_bills(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            amount INTEGER NOT NULL,
            category_id INTEGER NOT NULL REFERENCES categories(id),
            payment_method_id INTEGER REFERENCES payment_methods(id),
            frequency TEXT NOT NULL,
            next_due_date INTEGER NOT NULL,
            remind_days_before INTEGER NOT NULL DEFAULT 3,
            is_active INTEGER NOT NULL DEFAULT 1
          )''');
        await db.execute('''
          CREATE TABLE debts(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            kind TEXT NOT NULL,
            person TEXT NOT NULL,
            amount INTEGER NOT NULL,
            date INTEGER NOT NULL,
            due_date INTEGER,
            note TEXT NOT NULL DEFAULT '',
            status TEXT NOT NULL DEFAULT 'open'
          )''');
        await db.execute('''
          CREATE TABLE transactions(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            type TEXT NOT NULL,
            amount INTEGER NOT NULL,
            category_id INTEGER NOT NULL REFERENCES categories(id),
            payment_method_id INTEGER REFERENCES payment_methods(id),
            recurring_bill_id INTEGER REFERENCES recurring_bills(id) ON DELETE SET NULL,
            debt_id INTEGER REFERENCES debts(id) ON DELETE SET NULL,
            date INTEGER NOT NULL,
            note TEXT NOT NULL DEFAULT '',
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE attachments(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            transaction_id INTEGER NOT NULL
              REFERENCES transactions(id) ON DELETE CASCADE,
            file_path TEXT NOT NULL,
            created_at INTEGER NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE budgets(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            category_id INTEGER NOT NULL UNIQUE REFERENCES categories(id) ON DELETE CASCADE,
            amount INTEGER NOT NULL,
            is_active INTEGER NOT NULL DEFAULT 1
          )''');

        await db.execute('CREATE INDEX idx_tx_date ON transactions(date)');
        await db.execute('CREATE INDEX idx_tx_type_date ON transactions(type, date)');
        await db.execute('CREATE INDEX idx_tx_debt ON transactions(debt_id)');
        await db.execute('CREATE INDEX idx_att_tx ON attachments(transaction_id)');

        final batch = db.batch();
        for (final c in _defaultCategories) {
          batch.insert('categories', c.toMap());
        }
        for (final pm in _defaultMethods) {
          batch.insert('payment_methods', pm.toMap());
        }
        await batch.commit(noResult: true);
      },
    );
  }

  /// Warna semantik untuk kategori bawaan (juga dipakai saat migrasi DB).
  static const Map<String, int> kSemanticDefaultColors = {
    'Gaji': 0xFF16A34A,             // Hijau zamrud (penghasilan)
    'Bonus': 0xFFD97706,            // Emas / amber (bonus/hadiah)
    'Penjualan': 0xFF0284C7,        // Biru langit (bisnis)
    'Transfer Masuk': 0xFF0D9488,   // Teal (arus masuk)
    'Makan & Minum': 0xFFEA580C,    // Oranye hangat (kuliner)
    'Transportasi': 0xFF2563EB,     // Biru laut (perjalanan)
    'Belanja': 0xFFDB2777,          // Pink magenta (shopping)
    'Tagihan': 0xFFDC2626,          // Merah tegas (tagihan)
    'Listrik': 0xFFEAB308,          // Kuning petir (listrik)
    'Internet & Pulsa': 0xFF0891B2, // Biru cyan (jaringan)
    'Kesehatan': 0xFFE11D48,        // Merah medis / rose
    'Hiburan': 0xFF7C3AED,          // Ungu (hiburan)
    'Pendidikan': 0xFF4338CA,       // Indigo (akademik)
    'Lainnya': 0xFF64748B,          // Abu slate
  };

  static const _defaultCategories = [
    Category(name: 'Gaji', type: TxType.income, icon: 'salary', color: 0xFF16A34A, isDefault: true),
    Category(name: 'Bonus', type: TxType.income, icon: 'bonus', color: 0xFFD97706, isDefault: true),
    Category(name: 'Penjualan', type: TxType.income, icon: 'sales', color: 0xFF0284C7, isDefault: true),
    Category(name: 'Transfer Masuk', type: TxType.income, icon: 'transfer_in', color: 0xFF0D9488, isDefault: true),
    Category(name: 'Lainnya', type: TxType.income, icon: 'other_in', color: 0xFF64748B, isDefault: true),
    Category(name: 'Makan & Minum', type: TxType.expense, icon: 'food', color: 0xFFEA580C, isDefault: true),
    Category(name: 'Transportasi', type: TxType.expense, icon: 'transport', color: 0xFF2563EB, isDefault: true),
    Category(name: 'Belanja', type: TxType.expense, icon: 'shopping', color: 0xFFDB2777, isDefault: true),
    Category(name: 'Tagihan', type: TxType.expense, icon: 'bill', color: 0xFFDC2626, isDefault: true),
    Category(name: 'Listrik', type: TxType.expense, icon: 'electric', color: 0xFFEAB308, isDefault: true),
    Category(name: 'Internet & Pulsa', type: TxType.expense, icon: 'wifi', color: 0xFF0891B2, isDefault: true),
    Category(name: 'Kesehatan', type: TxType.expense, icon: 'health', color: 0xFFE11D48, isDefault: true),
    Category(name: 'Hiburan', type: TxType.expense, icon: 'fun', color: 0xFF7C3AED, isDefault: true),
    Category(name: 'Pendidikan', type: TxType.expense, icon: 'education', color: 0xFF4338CA, isDefault: true),
    Category(name: 'Lainnya', type: TxType.expense, icon: 'other_out', color: 0xFF64748B, isDefault: true),
    // Kategori sistem untuk Hutang & Piutang
    Category(name: 'Pinjaman Diterima', type: TxType.income, icon: 'debt', color: 0xFF14B8A6, isDefault: true, isSystem: true),
    Category(name: 'Terima Piutang', type: TxType.income, icon: 'debt', color: 0xFF22C55E, isDefault: true, isSystem: true),
    Category(name: 'Bayar Hutang', type: TxType.expense, icon: 'debt', color: 0xFFEF4444, isDefault: true, isSystem: true),
    Category(name: 'Memberi Pinjaman', type: TxType.expense, icon: 'debt', color: 0xFFF97316, isDefault: true, isSystem: true),
  ];

  static const _defaultMethods = [
    PaymentMethod(name: 'Tunai', icon: 'cash'),
    PaymentMethod(name: 'Transfer', icon: 'bank'),
    PaymentMethod(name: 'QRIS', icon: 'qris'),
    PaymentMethod(name: 'E-Wallet', icon: 'ewallet'),
    PaymentMethod(name: 'Kartu', icon: 'card'),
  ];
}
