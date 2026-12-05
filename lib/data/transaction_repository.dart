import 'package:sqflite/sqflite.dart';

import '../models/category.dart';
import '../models/transaction_item.dart';
import '../utils/formatters.dart';

/// Đọc/ghi giao dịch và loại dịch vụ. SQL viết tay, không ORM.
class TransactionRepository {
  final Database db;

  TransactionRepository(this.db);

  Future<List<Category>> getCategories() async {
    final rows = await db.query('categories', orderBy: 'id');
    return rows.map(Category.fromMap).toList();
  }

  /// Thêm loại dịch vụ người dùng tự tạo. Tên được cắt khoảng trắng hai đầu;
  /// tên rỗng, quá dài hoặc icon ngoài [kCategoryIcons] ném [ArgumentError];
  /// trùng tên (không phân biệt hoa thường) ném [CategoryNameTakenException].
  Future<Category> insertCategory(String name, int icon) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.length > kCategoryNameMaxLength) {
      throw ArgumentError.value(name, 'name', 'độ dài không hợp lệ');
    }
    if (!kCategoryIcons.any((i) => i.codePoint == icon)) {
      throw ArgumentError.value(icon, 'icon', 'không có trong kCategoryIcons');
    }
    final existing = await getCategories();
    if (existing.any((c) => sameCategoryName(c.name, trimmed))) {
      throw CategoryNameTakenException(trimmed);
    }
    final id = await db.insert('categories', {'name': trimmed, 'icon': icon});
    return Category(id: id, name: trimmed, icon: icon);
  }

  /// Thêm giao dịch, trả về bản ghi có `id`.
  Future<TransactionItem> insert(TransactionItem item) async {
    _validate(item);
    final id = await db.insert('transactions', item.toMap()..remove('id'));
    return item.copyWith(id: id);
  }

  /// Cập nhật giao dịch đã có. Trả về số dòng bị ảnh hưởng.
  Future<int> update(TransactionItem item) {
    final id = item.id;
    if (id == null) throw ArgumentError('Giao dịch chưa có id');
    _validate(item);
    return db.update(
      'transactions',
      item.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> delete(int id) =>
      db.delete('transactions', where: 'id = ?', whereArgs: [id]);

  Future<TransactionItem?> getById(int id) async {
    final rows = await db.query(
      'transactions',
      where: 'id = ?',
      whereArgs: [id],
    );
    return rows.isEmpty ? null : TransactionItem.fromMap(rows.first);
  }

  /// Giao dịch trong tháng chứa [month], sắp theo thời gian tăng dần.
  Future<List<TransactionItem>> getByMonth(DateTime month) async {
    final rows = await db.query(
      'transactions',
      where: 'created_at >= ? AND created_at < ?',
      whereArgs: [
        startOfMonth(month).millisecondsSinceEpoch,
        startOfNextMonth(month).millisecondsSinceEpoch,
      ],
      orderBy: 'created_at ASC, id ASC',
    );
    return rows.map(TransactionItem.fromMap).toList();
  }

  void _validate(TransactionItem item) {
    if (item.amount <= 0) {
      throw ArgumentError.value(item.amount, 'amount', 'phải lớn hơn 0');
    }
  }
}

/// So tên loại không phân biệt hoa thường và khoảng trắng hai đầu. So bằng
/// Dart (Unicode) vì `lower()` của SQLite chỉ xử lý chữ ASCII.
bool sameCategoryName(String a, String b) =>
    a.trim().toLowerCase() == b.trim().toLowerCase();

/// Đã có loại dịch vụ trùng tên.
class CategoryNameTakenException implements Exception {
  final String name;
  const CategoryNameTakenException(this.name);

  @override
  String toString() => 'CategoryNameTakenException: $name';
}
