import 'package:expense_app/data/budget_repository.dart';
import 'package:expense_app/data/transaction_repository.dart';
import 'package:expense_app/models/budget.dart';
import 'package:expense_app/models/transaction_item.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'helpers/test_db.dart';

void main() {
  late Database db;
  late BudgetRepository budgets;
  late TransactionRepository txs;

  const food = 1;
  const transport = 2;

  setUp(() async {
    db = await openTestDatabase();
    budgets = BudgetRepository(db);
    txs = TransactionRepository(db);
  });
  tearDown(() => db.close());

  Future<TransactionItem> spend(int amount, DateTime at, {int cat = food}) =>
      txs.insert(
        TransactionItem(amount: amount, categoryId: cat, createdAt: at),
      );

  Future<BudgetStatus> statusOf(String month, int cat) async {
    final list = await budgets.getStatusesForMonth(month);
    return list.firstWhere((s) => s.budget.categoryId == cat);
  }

  test('ví dụ nghiệm thu: 1.800.000 chi 500.000 còn 1.300.000', () async {
    await budgets.upsert(
      const Budget(categoryId: food, month: '2025-10', limitAmount: 1800000),
    );
    final tx = await spend(500000, DateTime(2025, 10, 12, 9));

    var s = await statusOf('2025-10', food);
    expect(s.spent, 500000);
    expect(s.remaining, 1300000);

    await txs.update(tx.copyWith(amount: 700000));
    s = await statusOf('2025-10', food);
    expect(s.spent, 700000);
    expect(s.remaining, 1100000);

    await txs.delete(tx.id!);
    s = await statusOf('2025-10', food);
    expect(s.spent, 0);
    expect(s.remaining, 1800000);
  });

  test('thêm giao dịch làm tăng số đã chi', () async {
    expect(await budgets.spentFor(food, '2025-10'), 0);
    await spend(100000, DateTime(2025, 10, 1));
    await spend(250000, DateTime(2025, 10, 20));
    expect(await budgets.spentFor(food, '2025-10'), 350000);
  });

  test('sửa số tiền giao dịch thì số đã chi cập nhật', () async {
    final tx = await spend(100000, DateTime(2025, 10, 5));
    await txs.update(tx.copyWith(amount: 300000));
    expect(await budgets.spentFor(food, '2025-10'), 300000);
  });

  test('đổi loại giao dịch thì chuyển số đã chi sang loại mới', () async {
    final tx = await spend(100000, DateTime(2025, 10, 5));
    await txs.update(tx.copyWith(categoryId: transport));
    expect(await budgets.spentFor(food, '2025-10'), 0);
    expect(await budgets.spentFor(transport, '2025-10'), 100000);
  });

  test('xóa giao dịch thì số đã chi giảm', () async {
    final tx = await spend(100000, DateTime(2025, 10, 5));
    await spend(50000, DateTime(2025, 10, 6));
    await txs.delete(tx.id!);
    expect(await budgets.spentFor(food, '2025-10'), 50000);
  });

  test('sang tháng mới bắt đầu từ 0', () async {
    await spend(100000, DateTime(2025, 10, 31, 23));
    await budgets.upsert(
      const Budget(categoryId: food, month: '2025-11', limitAmount: 1000000),
    );
    final s = await statusOf('2025-11', food);
    expect(s.spent, 0);
    expect(s.remaining, 1000000);
  });

  test(
    'ranh giới tháng: ms cuối tháng trước và ms đầu tháng sau bị loại',
    () async {
      final start = DateTime(2025, 10);
      final next = DateTime(2025, 11);
      await spend(1, start.subtract(const Duration(milliseconds: 1)));
      await spend(10, start);
      await spend(100, next.subtract(const Duration(milliseconds: 1)));
      await spend(1000, next);
      expect(await budgets.spentFor(food, '2025-10'), 110);
      await budgets.upsert(
        const Budget(categoryId: food, month: '2025-10', limitAmount: 500),
      );
      expect((await statusOf('2025-10', food)).spent, 110);
    },
  );

  test('statuses chỉ tính loại tương ứng, sắp theo id loại', () async {
    await budgets.upsert(
      const Budget(categoryId: transport, month: '2025-10', limitAmount: 200),
    );
    await budgets.upsert(
      const Budget(categoryId: food, month: '2025-10', limitAmount: 100),
    );
    await spend(30, DateTime(2025, 10, 2), cat: transport);
    await spend(5, DateTime(2025, 10, 2), cat: 3);
    final list = await budgets.getStatusesForMonth('2025-10');
    expect(list.map((s) => s.budget.categoryId), [food, transport]);
    expect(list.map((s) => s.spent), [0, 30]);
  });

  test('upsert cập nhật thay vì tạo bản trùng', () async {
    final first = await budgets.upsert(
      const Budget(categoryId: food, month: '2025-10', limitAmount: 100),
    );
    final second = await budgets.upsert(
      const Budget(categoryId: food, month: '2025-10', limitAmount: 200),
    );
    expect(second.id, first.id);
    final list = await budgets.getForMonth('2025-10');
    expect(list, hasLength(1));
    expect(list.single.limitAmount, 200);

    await budgets.upsert(
      Budget(
        id: first.id,
        categoryId: food,
        month: '2025-10',
        limitAmount: 300,
      ),
    );
    expect((await budgets.getForMonth('2025-10')).single.limitAmount, 300);
  });

  test('upsert từ chối hạn mức <= 0', () async {
    expect(
      () => budgets.upsert(
        const Budget(categoryId: food, month: '2025-10', limitAmount: 0),
      ),
      throwsArgumentError,
    );
  });

  test('xóa hạn mức', () async {
    final b = await budgets.upsert(
      const Budget(categoryId: food, month: '2025-10', limitAmount: 100),
    );
    await budgets.delete(b.id!);
    expect(await budgets.getForMonth('2025-10'), isEmpty);
  });

  test('sao chép tháng trước, không ghi đè hạn mức đã có', () async {
    await budgets.upsert(
      const Budget(categoryId: food, month: '2025-09', limitAmount: 100),
    );
    await budgets.upsert(
      const Budget(categoryId: transport, month: '2025-09', limitAmount: 200),
    );
    await budgets.upsert(
      const Budget(categoryId: food, month: '2025-10', limitAmount: 999),
    );
    final copied = await budgets.copyFromPreviousMonth('2025-10');
    expect(copied, 1);
    final list = await budgets.getForMonth('2025-10');
    expect(list.map((b) => (b.categoryId, b.limitAmount)), [
      (food, 999),
      (transport, 200),
    ]);
    expect(await budgets.copyFromPreviousMonth('2025-10'), 0);
  });

  test('sao chép từ tháng 12 sang tháng 1 năm sau', () async {
    await budgets.upsert(
      const Budget(categoryId: food, month: '2025-12', limitAmount: 100),
    );
    expect(await budgets.copyFromPreviousMonth('2026-01'), 1);
    expect((await budgets.getForMonth('2026-01')).single.limitAmount, 100);
  });

  test('tháng trước không có hạn mức thì sao chép 0', () async {
    expect(await budgets.copyFromPreviousMonth('2025-10'), 0);
  });
}
