/// Nguồn tạo giao dịch.
enum TransactionSource {
  manual('manual'),
  bankNotification('bank_notification');

  final String value;
  const TransactionSource(this.value);

  static TransactionSource fromValue(String value) =>
      values.firstWhere((s) => s.value == value, orElse: () => manual);
}

/// Một giao dịch chi tiêu. `amount` là số nguyên VND, `createdAt` theo giờ máy.
class TransactionItem {
  final int? id;
  final int amount;
  final int categoryId;
  final String? note;
  final DateTime createdAt;
  final TransactionSource source;

  const TransactionItem({
    this.id,
    required this.amount,
    required this.categoryId,
    this.note,
    required this.createdAt,
    this.source = TransactionSource.manual,
  });

  factory TransactionItem.fromMap(Map<String, Object?> map) => TransactionItem(
    id: map['id'] as int?,
    amount: map['amount'] as int,
    categoryId: map['category_id'] as int,
    note: map['note'] as String?,
    createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    source: TransactionSource.fromValue(map['source'] as String),
  );

  /// Map để ghi DB. Không gồm `id` khi `id == null` (để SQLite tự tăng).
  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'amount': amount,
    'category_id': categoryId,
    'note': note,
    'created_at': createdAt.millisecondsSinceEpoch,
    'source': source.value,
  };

  TransactionItem copyWith({
    int? id,
    int? amount,
    int? categoryId,
    String? note,
    DateTime? createdAt,
    TransactionSource? source,
  }) => TransactionItem(
    id: id ?? this.id,
    amount: amount ?? this.amount,
    categoryId: categoryId ?? this.categoryId,
    note: note ?? this.note,
    createdAt: createdAt ?? this.createdAt,
    source: source ?? this.source,
  );
}
