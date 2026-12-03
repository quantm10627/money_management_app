import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'helpers/test_db.dart';

void main() {
  late Database db;

  setUp(() async => db = await openTestDatabase());
  tearDown(() => db.close());

  test('tạo đủ 4 bảng', () async {
    final rows = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' "
      "AND name NOT LIKE 'sqlite_%' AND name != 'android_metadata'",
    );
    expect(rows.map((r) => r['name']).toSet(), {
      'categories',
      'transactions',
      'budgets',
      'pending_bank_events',
    });
  });

  test('seed 6 loại dịch vụ theo đúng thứ tự', () async {
    final rows = await db.query('categories', orderBy: 'id');
    expect(rows.map((r) => r['name']).toList(), [
      'Ăn uống',
      'Di chuyển',
      'Mua sắm',
      'Hóa đơn',
      'Giải trí',
      'Khác',
    ]);
  });

  test('budgets UNIQUE(category_id, month)', () async {
    await db.insert('budgets', {
      'category_id': 1,
      'month': '2025-10',
      'limit_amount': 1000,
    });
    expect(
      () => db.insert('budgets', {
        'category_id': 1,
        'month': '2025-10',
        'limit_amount': 2000,
      }),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('pending_bank_events raw_hash UNIQUE', () async {
    final row = {
      'amount': 1000,
      'occurred_at': 0,
      'bank': 'x',
      'raw_hash': 'h',
      'status': 'pending',
    };
    await db.insert('pending_bank_events', row);
    expect(
      () => db.insert('pending_bank_events', row),
      throwsA(isA<DatabaseException>()),
    );
  });
}
