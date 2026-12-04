import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../models/transaction_item.dart';
import '../utils/formatters.dart';

/// Một dòng giao dịch: icon – tên dịch vụ (ghi chú bên dưới) – số tiền – giờ.
class TransactionTile extends StatelessWidget {
  final TransactionItem transaction;
  final Category? category;
  final VoidCallback? onTap;

  const TransactionTile({
    super.key,
    required this.transaction,
    required this.category,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final note = transaction.note?.trim() ?? '';
    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: scheme.primaryContainer,
        foregroundColor: scheme.onPrimaryContainer,
        child: Icon(category?.iconData ?? Icons.category),
      ),
      title: Text(category?.name ?? 'Không rõ'),
      subtitle: note.isEmpty
          ? null
          : Text(note, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            formatMoney(transaction.amount),
            style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          Text(
            formatTime(transaction.createdAt),
            style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
