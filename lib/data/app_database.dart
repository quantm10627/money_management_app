import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Mở và khởi tạo cơ sở dữ liệu SQLite (DB version 1, đủ 4 bảng).
class AppDatabase {
  static const fileName = 'expense_app.db';
  static const version = 1;

  /// Loại dịch vụ mặc định: (tên, icon).
  static final List<(String, IconData)> seedCategories = [
    ('Ăn uống', Icons.restaurant),
    ('Di chuyển', Icons.directions_car),
    ('Mua sắm', Icons.shopping_bag),
    ('Hóa đơn', Icons.receipt_long),
    ('Giải trí', Icons.movie),
    ('Khác', Icons.more_horiz),
  ];

  static Database? _instance;

  /// DB dùng chung trên thiết bị.
  static Future<Database> instance() async {
    final existing = _instance;
    if (existing != null) return existing;
    final dir = await getDatabasesPath();
    final db = await open(databaseFactory, p.join(dir, fileName));
    _instance = db;
    return db;
  }

  /// Mở DB bằng một factory bất kỳ (test truyền `databaseFactoryFfi` và
  /// `inMemoryDatabasePath`).
  static Future<Database> open(DatabaseFactory factory, String path) {
    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: version,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: _onCreate,
      ),
    );
  }

  static Future<void> _onCreate(Database db, int version) async {
    final batch = db.batch();
    batch.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        icon INTEGER NOT NULL
      )
    ''');
    batch.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        amount INTEGER NOT NULL CHECK (amount > 0),
        category_id INTEGER NOT NULL REFERENCES categories(id),
        note TEXT,
        created_at INTEGER NOT NULL,
        source TEXT NOT NULL DEFAULT 'manual'
      )
    ''');
    batch.execute(
      'CREATE INDEX idx_transactions_created_at ON transactions(created_at)',
    );
    batch.execute('''
      CREATE TABLE budgets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category_id INTEGER NOT NULL REFERENCES categories(id),
        month TEXT NOT NULL,
        limit_amount INTEGER NOT NULL CHECK (limit_amount > 0),
        UNIQUE(category_id, month)
      )
    ''');
    batch.execute('''
      CREATE TABLE pending_bank_events (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        amount INTEGER NOT NULL,
        occurred_at INTEGER NOT NULL,
        bank TEXT NOT NULL,
        raw_hash TEXT NOT NULL UNIQUE,
        status TEXT NOT NULL DEFAULT 'pending'
      )
    ''');
    for (final (name, icon) in seedCategories) {
      batch.insert('categories', {'name': name, 'icon': icon.codePoint});
    }
    await batch.commit(noResult: true);
  }
}
