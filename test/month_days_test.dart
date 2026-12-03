import 'package:expense_app/models/transaction_item.dart';
import 'package:expense_app/utils/month_days.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final farFuture = DateTime(2030, 1, 1);

  TransactionItem tx(int id, int amount, DateTime at) =>
      TransactionItem(id: id, amount: amount, categoryId: 1, createdAt: at);

  test('tháng 2/2025 có 28 ngày, mới nhất ở trên', () {
    final days = buildMonthDays(DateTime(2025, 2), [], now: farFuture);
    expect(days, hasLength(28));
    expect(days.first.day, DateTime(2025, 2, 28));
    expect(days.last.day, DateTime(2025, 2, 1));
    expect(days.every((d) => d.isEmpty), isTrue);
  });

  test('tháng 2/2024 (năm nhuận) có 29 ngày', () {
    final days = buildMonthDays(DateTime(2024, 2), [], now: farFuture);
    expect(days, hasLength(29));
    expect(days.first.day, DateTime(2024, 2, 29));
  });

  test('tháng 30 ngày', () {
    final days = buildMonthDays(DateTime(2025, 11), [], now: farFuture);
    expect(days, hasLength(30));
    expect(days.first.day, DateTime(2025, 11, 30));
  });

  test('tháng 31 ngày (kể cả tháng 12)', () {
    expect(
      buildMonthDays(DateTime(2025, 10), [], now: farFuture),
      hasLength(31),
    );
    final dec = buildMonthDays(DateTime(2025, 12), [], now: farFuture);
    expect(dec, hasLength(31));
    expect(dec.first.day, DateTime(2025, 12, 31));
  });

  test('tháng hiện tại chỉ đến hôm nay', () {
    final now = DateTime(2025, 10, 12, 9, 15);
    final days = buildMonthDays(DateTime(2025, 10, 20), [], now: now);
    expect(days, hasLength(12));
    expect(days.first.day, DateTime(2025, 10, 12));
    expect(days.last.day, DateTime(2025, 10, 1));
  });

  test('ngày 1 của tháng hiện tại chỉ có 1 ngày', () {
    final days = buildMonthDays(
      DateTime(2025, 10),
      [],
      now: DateTime(2025, 10, 1, 0, 5),
    );
    expect(days, hasLength(1));
  });

  test('tháng tương lai trả về rỗng', () {
    final now = DateTime(2025, 10, 12);
    expect(buildMonthDays(DateTime(2025, 11), [], now: now), isEmpty);
    expect(buildMonthDays(DateTime(2026, 1), [], now: now), isEmpty);
  });

  test('nhóm theo ngày và sắp theo giờ tăng dần, tính tổng', () {
    final txs = [
      tx(1, 50000, DateTime(2025, 9, 5, 20, 0)),
      tx(2, 20000, DateTime(2025, 9, 5, 7, 30)),
      tx(3, 30000, DateTime(2025, 9, 30, 12, 0)),
      tx(4, 10000, DateTime(2025, 9, 5, 7, 30)),
    ];
    final days = buildMonthDays(DateTime(2025, 9), txs, now: farFuture);
    final day5 = days.firstWhere((d) => d.day == DateTime(2025, 9, 5));
    expect(day5.transactions.map((t) => t.id), [2, 4, 1]);
    expect(day5.total, 80000);
    expect(days.first.transactions.single.id, 3);
    expect(days.where((d) => !d.isEmpty), hasLength(2));
  });

  test('bỏ qua giao dịch ngoài tháng', () {
    final txs = [tx(1, 1000, DateTime(2025, 8, 31, 23, 59))];
    final days = buildMonthDays(DateTime(2025, 9), txs, now: farFuture);
    expect(days.every((d) => d.isEmpty), isTrue);
  });

  test('2 giao dịch 1.000.000 và 3.000.000 ngày 12/10/2025 chỉ ở ngày đó', () {
    final txs = [
      tx(1, 3000000, DateTime(2025, 10, 12, 18, 0)),
      tx(2, 1000000, DateTime(2025, 10, 12, 8, 0)),
    ];
    final days = buildMonthDays(
      DateTime(2025, 10),
      txs,
      now: DateTime(2025, 10, 20),
    );
    expect(days, hasLength(20));
    for (final d in days) {
      if (d.day == DateTime(2025, 10, 12)) {
        expect(d.transactions.map((t) => t.amount), [1000000, 3000000]);
        expect(d.total, 4000000);
      } else {
        expect(d.isEmpty, isTrue, reason: '${d.day}');
      }
    }
  });
}
