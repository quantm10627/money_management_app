import 'package:expense_app/models/category.dart';
import 'package:expense_app/data/app_database.dart';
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

  test('seed khớp kSeedCategoryCount và đầu bảng kCategoryIcons', () {
    expect(AppDatabase.seedCategories, hasLength(kSeedCategoryCount));
    for (final (i, (_, icon)) in AppDatabase.seedCategories.indexed) {
      expect(kCategoryIcons[i], icon);
    }
    // Không có icon trùng trong bảng chọn.
    expect(kCategoryIcons.toSet(), hasLength(kCategoryIcons.length));
  });
}
