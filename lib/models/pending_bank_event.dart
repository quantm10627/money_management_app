enum PendingStatus {
  pending('pending'),
  done('done'),
  dismissed('dismissed');

  final String value;
  const PendingStatus(this.value);

  static PendingStatus fromValue(String value) =>
      values.firstWhere((s) => s.value == value, orElse: () => pending);
}

/// Giao dịch tiền ra đọc từ thông báo ngân hàng, chờ người dùng phân loại.
/// Không lưu nội dung gốc của thông báo, chỉ lưu hash để chống trùng.
class PendingBankEvent {
  final int? id;
  final int amount;
  final DateTime occurredAt;
  final String bank;
  final String rawHash;
  final PendingStatus status;

  const PendingBankEvent({
    this.id,
    required this.amount,
    required this.occurredAt,
    required this.bank,
    required this.rawHash,
    this.status = PendingStatus.pending,
  });

  factory PendingBankEvent.fromMap(Map<String, Object?> map) =>
      PendingBankEvent(
        id: map['id'] as int?,
        amount: map['amount'] as int,
        occurredAt: DateTime.fromMillisecondsSinceEpoch(
          map['occurred_at'] as int,
        ),
        bank: map['bank'] as String,
        rawHash: map['raw_hash'] as String,
        status: PendingStatus.fromValue(map['status'] as String),
      );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'amount': amount,
    'occurred_at': occurredAt.millisecondsSinceEpoch,
    'bank': bank,
    'raw_hash': rawHash,
    'status': status.value,
  };
}
