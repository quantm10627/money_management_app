import 'package:sqflite/sqflite.dart';

import '../models/pending_bank_event.dart';
import '../models/transaction_item.dart';

/// Đọc/ghi bảng `pending_bank_events` (giao dịch ngân hàng chờ phân loại).
class PendingRepository {
  final Database db;

  PendingRepository(this.db);

  /// Thêm event nếu `raw_hash` chưa có. Trả về event có `id`, hoặc null nếu
  /// đã tồn tại (cùng một thông báo nhận lại lần nữa).
  Future<PendingBankEvent?> insertIfNew(PendingBankEvent event) {
    return db.transaction((txn) async {
      final existing = await txn.query(
        'pending_bank_events',
        columns: ['id'],
        where: 'raw_hash = ?',
        whereArgs: [event.rawHash],
      );
      if (existing.isNotEmpty) return null;
      final id = await txn.insert(
        'pending_bank_events',
        event.toMap()..remove('id'),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
      if (id <= 0) return null;
      return PendingBankEvent(
        id: id,
        amount: event.amount,
        occurredAt: event.occurredAt,
        bank: event.bank,
        rawHash: event.rawHash,
        status: event.status,
      );
    });
  }

  /// Các event đang chờ, mới nhất ở trên.
  Future<List<PendingBankEvent>> getPending() async {
    final rows = await db.query(
      'pending_bank_events',
      where: 'status = ?',
      whereArgs: [PendingStatus.pending.value],
      orderBy: 'occurred_at DESC, id DESC',
    );
    return rows.map(PendingBankEvent.fromMap).toList();
  }

  Future<int> countPending() async {
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM pending_bank_events WHERE status = ?',
      [PendingStatus.pending.value],
    );
    return rows.first['c'] as int;
  }

  Future<PendingBankEvent?> getById(int id) async {
    final rows = await db.query(
      'pending_bank_events',
      where: 'id = ?',
      whereArgs: [id],
    );
    return rows.isEmpty ? null : PendingBankEvent.fromMap(rows.first);
  }

  Future<int> markDone(int id) => _setStatus(db, id, PendingStatus.done);

  Future<int> dismiss(int id) => _setStatus(db, id, PendingStatus.dismissed);

  /// Lưu giao dịch (luôn với `source = bank_notification`) và đánh dấu event
  /// là `done` trong cùng một DB transaction. Trả về giao dịch có `id`.
  Future<TransactionItem> completeWithTransaction(
    int eventId,
    TransactionItem tx,
  ) {
    if (tx.amount <= 0) {
      throw ArgumentError.value(tx.amount, 'amount', 'phải lớn hơn 0');
    }
    final item = tx.copyWith(source: TransactionSource.bankNotification);
    return db.transaction((txn) async {
      final map = item.toMap()..remove('id');
      final id = await txn.insert('transactions', map);
      final updated = await _setStatus(txn, eventId, PendingStatus.done);
      if (updated == 0) {
        throw StateError('Không tìm thấy giao dịch chờ id=$eventId');
      }
      return item.copyWith(id: id);
    });
  }

  static Future<int> _setStatus(
    DatabaseExecutor executor,
    int id,
    PendingStatus status,
  ) => executor.update(
    'pending_bank_events',
    {'status': status.value},
    where: 'id = ?',
    whereArgs: [id],
  );
}
