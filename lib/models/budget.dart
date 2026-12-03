/// Hạn mức chi của một loại dịch vụ trong một tháng (`month` dạng `YYYY-MM`).
class Budget {
  final int? id;
  final int categoryId;
  final String month;
  final int limitAmount;

  const Budget({
    this.id,
    required this.categoryId,
    required this.month,
    required this.limitAmount,
  });

  factory Budget.fromMap(Map<String, Object?> map) => Budget(
    id: map['id'] as int?,
    categoryId: map['category_id'] as int,
    month: map['month'] as String,
    limitAmount: map['limit_amount'] as int,
  );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'category_id': categoryId,
    'month': month,
    'limit_amount': limitAmount,
  };
}

/// Trạng thái hiển thị của một ngân sách theo phần trăm đã chi.
enum BudgetLevel { normal, warning, over }

/// Ngân sách kèm số đã chi (tính bằng SQL, không lưu).
class BudgetStatus {
  final Budget budget;
  final int spent;

  const BudgetStatus({required this.budget, required this.spent});

  int get remaining => budget.limitAmount - spent;

  /// Tỉ lệ đã chi trên hạn mức (có thể > 1).
  double get ratio =>
      budget.limitAmount <= 0 ? 1 : spent / budget.limitAmount.toDouble();

  /// Dưới 80% bình thường, 80%–100% cảnh báo, trên 100% vượt.
  BudgetLevel get level {
    if (spent > budget.limitAmount) return BudgetLevel.over;
    if (spent * 100 >= budget.limitAmount * 80) return BudgetLevel.warning;
    return BudgetLevel.normal;
  }
}
