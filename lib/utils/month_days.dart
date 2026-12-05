import '../models/transaction_item.dart';

/// Một ngày trong danh sách giao dịch: ngày (00:00), các giao dịch của ngày
/// đó sắp theo giờ tăng dần, và tổng tiền.
class DayGroup {
  final DateTime day;
  final List<TransactionItem> transactions;

  /// Tổng tiền của ngày, tính một lần khi dựng nhóm.
  final int total;

  DayGroup(this.day, this.transactions)
    : total = transactions.fold(0, (sum, t) => sum + t.amount);

  bool get isEmpty => transactions.isEmpty;
}

/// Dựng danh sách ngày của tháng chứa [month], ngày mới nhất ở trên.
///
/// - Tháng đã qua: đủ mọi ngày của tháng.
/// - Tháng hiện tại (theo [now]): từ ngày 1 đến hôm nay.
/// - Tháng tương lai: rỗng.
///
/// Giao dịch không thuộc các ngày được hiển thị sẽ bị bỏ qua.
List<DayGroup> buildMonthDays(
  DateTime month,
  List<TransactionItem> transactions, {
  required DateTime now,
}) {
  final first = DateTime(month.year, month.month);
  final today = DateTime(now.year, now.month, now.day);
  if (first.isAfter(today)) return const [];

  final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
  final isCurrentMonth = first.year == now.year && first.month == now.month;
  final lastDay = isCurrentMonth ? now.day : daysInMonth;

  final byDay = <int, List<TransactionItem>>{};
  for (final t in transactions) {
    final at = t.createdAt;
    if (at.year != first.year || at.month != first.month) continue;
    byDay.putIfAbsent(at.day, () => []).add(t);
  }

  return [
    for (var d = lastDay; d >= 1; d--)
      DayGroup(
        DateTime(first.year, first.month, d),
        (byDay[d] ?? <TransactionItem>[])..sort(_byTime),
      ),
  ];
}

int _byTime(TransactionItem a, TransactionItem b) {
  final c = a.createdAt.compareTo(b.createdAt);
  if (c != 0) return c;
  return (a.id ?? 0).compareTo(b.id ?? 0);
}
