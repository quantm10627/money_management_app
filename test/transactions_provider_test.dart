import 'package:expense_app/models/category.dart';
import 'package:expense_app/data/transaction_repository.dart';
import 'package:expense_app/models/transaction_item.dart';
import 'package:expense_app/providers/data_changes.dart';
import 'package:expense_app/providers/transactions_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'helpers/test_db.dart';

void main() {
  late Database db;
  late TransactionRepository repo;
  late DataChanges changes;
  late TransactionsProvider provider;
  final now = DateTime(2025, 10, 20, 10, 0);

  setUp(() async {
    db = await openTestDatabase();
    repo = TransactionRepository(db);
    changes = DataChanges();
    provider = TransactionsProvider(repo, changes, clock: () => now);
  });
  tearDown(() async {
    provider.dispose();
    await db.close();
  });

  TransactionItem tx(int amount, DateTime at) =>
      TransactionItem(amount: amount, categoryId: 1, createdAt: at);

  test('mặc định là tháng hiện tại, tải loại dịch vụ và ngày', () async {
    await provider.load();
    expect(provider.month, DateTime(2025, 10));
    expect(provider.categories, hasLength(6));
    expect(provider.categoriesById[1]!.name, 'Ăn uống');
    expect(provider.days, hasLength(20));
    expect(provider.loading, isFalse);
    expect(provider.loaded, isTrue);
  });

  test('chuyển tháng, không đi quá tháng hiện tại', () async {
    await provider.load();
    expect(provider.canGoNext, isFalse);
    await provider.nextMonth();
    expect(provider.month, DateTime(2025, 10));

    await provider.previousMonth();
    expect(provider.month, DateTime(2025, 9));
    expect(provider.days, hasLength(30));
    expect(provider.canGoNext, isTrue);

    await provider.nextMonth();
    expect(provider.month, DateTime(2025, 10));
  });

  test('thêm, sửa, xóa cập nhật danh sách và báo DataChanges', () async {
    await provider.load();
    final saved = await provider.add(tx(1000000, DateTime(2025, 10, 12, 8)));
    await provider.add(tx(3000000, DateTime(2025, 10, 12, 18)));
    expect(changes.transactionsVersion, 2);

    final day12 = provider.days.firstWhere(
      (d) => d.day == DateTime(2025, 10, 12),
    );
    expect(day12.transactions.map((t) => t.amount), [1000000, 3000000]);
    expect(provider.monthTotal, 4000000);

    await provider.update(saved.copyWith(amount: 2000000));
    expect(provider.monthTotal, 5000000);
    expect(changes.transactionsVersion, 3);

    await provider.delete(saved.id!);
    expect(provider.monthTotal, 3000000);
    expect(changes.transactionsVersion, 4);
  });

  test('tự tải lại khi nơi khác ghi giao dịch', () async {
    await provider.load();
    await repo.insert(tx(150000, DateTime(2025, 10, 5, 9)));
    changes.transactionsChanged();
    // Chờ lần tải lại do listener khởi chạy.
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(provider.monthTotal, 150000);
  });

  test('không tải lại khi chỉ ngân sách thay đổi', () async {
    await provider.load();
    var notified = 0;
    provider.addListener(() => notified++);
    changes.budgetsChanged();
    expect(notified, 0);
  });

  test('dispose gỡ listener khỏi DataChanges', () async {
    final other = TransactionsProvider(repo, changes, clock: () => now);
    other.dispose();
    // Không ném lỗi "used after disposed".
    changes.transactionsChanged();
  });

  test('có loại tự tạo (categoriesChanged) thì tải lại loại dịch vụ', () async {
    await provider.load();
    final c = await repo.insertCategory('Cà phê', kCategoryIcons[6].codePoint);
    changes.categoriesChanged();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(provider.categories, hasLength(7));
    expect(provider.categoriesById[c.id]!.name, 'Cà phê');
  });

  test('đã tải rồi thì mỗi lần tải lại chỉ báo listener một lần', () async {
    var count = 0;
    provider.addListener(() => count++);
    await provider.load();
    expect(count, 2); // lần đầu: đang tải + xong

    count = 0;
    await provider.add(tx(50000, DateTime(2025, 10, 5, 8)));
    expect(count, 1);
    count = 0;
    await provider.previousMonth();
    expect(count, 1);
  });
}
