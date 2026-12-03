import 'package:sqflite/sqflite.dart';

import '../models/budget.dart';
import '../utils/formatters.dart';

/// Đọc/ghi hạn mức theo loại và tháng. Số "đã chi" không lưu mà luôn tính
/// bằng SQL từ bảng `transactions`.
class BudgetRepository {
  final Database db;

  BudgetRepository(this.db);

  /// Mốc thời gian (mili giây) `[đầu tháng, đầu tháng sau)` của [month].
  static (int, int) monthBounds(String month) {
    final start = parseMonthKey(month);
    return (
      start.millisecondsSinceEpoch,
      startOfNextMonth(start).millisecondsSinceEpoch,
    );
  }

  /// Tổng đã chi của một loại trong tháng [month] (`YYYY-MM`).
  Future<int> spentFor(int categoryId, String month) async {
    final (from, to) = monthBounds(month);
    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS spent FROM transactions '
      'WHERE category_id = ? AND created_at >= ? AND created_at < ?',
      [categoryId, from, to],
    );
    return rows.first['spent'] as int;
  }

  /// Các hạn mức của tháng [month] kèm số đã chi, sắp theo id loại.
  /// Một truy vấn: budgets LEFT JOIN tổng chi theo loại trong tháng.
  Future<List<BudgetStatus>> getStatusesForMonth(String month) async {
    final (from, to) = monthBounds(month);
    final rows = await db.rawQuery(
      '''
      SELECT b.id, b.category_id, b.month, b.limit_amount,
             COALESCE(s.spent, 0) AS spent
      FROM budgets b
      LEFT JOIN (
        SELECT category_id, SUM(amount) AS spent
        FROM transactions
        WHERE created_at >= ? AND created_at < ?
        GROUP BY category_id
      ) s ON s.category_id = b.category_id
      WHERE b.month = ?
      ORDER BY b.category_id
      ''',
      [from, to, month],
    );
    return rows
        .map(
          (r) =>
              BudgetStatus(budget: Budget.fromMap(r), spent: r['spent'] as int),
        )
        .toList();
  }

  /// Hạn mức của tháng [month], sắp theo id loại.
  Future<List<Budget>> getForMonth(String month) async {
    final rows = await db.query(
      'budgets',
      where: 'month = ?',
      whereArgs: [month],
      orderBy: 'category_id',
    );
    return rows.map(Budget.fromMap).toList();
  }

  /// Thêm hoặc sửa hạn mức. Có `id` thì cập nhật theo id; không có thì thêm
  /// mới, trùng (loại, tháng) thì ghi đè hạn mức. Trả về bản ghi có `id`.
  Future<Budget> upsert(Budget budget) async {
    if (budget.limitAmount <= 0) {
      throw ArgumentError.value(
        budget.limitAmount,
        'limitAmount',
        'phải lớn hơn 0',
      );
    }
    final id = budget.id;
    if (id != null) {
      await db.update(
        'budgets',
        budget.toMap()..remove('id'),
        where: 'id = ?',
        whereArgs: [id],
      );
      return budget;
    }
    await db.rawInsert(
      'INSERT INTO budgets (category_id, month, limit_amount) VALUES (?, ?, ?) '
      'ON CONFLICT(category_id, month) '
      'DO UPDATE SET limit_amount = excluded.limit_amount',
      [budget.categoryId, budget.month, budget.limitAmount],
    );
    final rows = await db.query(
      'budgets',
      columns: ['id'],
      where: 'category_id = ? AND month = ?',
      whereArgs: [budget.categoryId, budget.month],
    );
    return Budget(
      id: rows.first['id'] as int,
      categoryId: budget.categoryId,
      month: budget.month,
      limitAmount: budget.limitAmount,
    );
  }

  Future<int> delete(int id) =>
      db.delete('budgets', where: 'id = ?', whereArgs: [id]);

  /// Sao chép hạn mức tháng trước sang [month] cho các loại chưa có hạn mức
  /// trong [month] (không ghi đè). Trả về số hạn mức đã sao chép.
  Future<int> copyFromPreviousMonth(String month) {
    final previous = monthKey(addMonths(parseMonthKey(month), -1));
    return db.rawUpdate(
      'INSERT OR IGNORE INTO budgets (category_id, month, limit_amount) '
      'SELECT category_id, ?, limit_amount FROM budgets WHERE month = ?',
      [month, previous],
    );
  }
}
