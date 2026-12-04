import 'package:material_ui/material_ui.dart';

import '../models/transaction_item.dart';
import '../utils/formatters.dart';
import '../utils/month_days.dart';

/// Khung của một ngày: tiêu đề `Thứ Hai, 12/10/2025` (kèm tổng tiền nếu có
/// giao dịch) và các dòng giao dịch. Ngày trống chỉ có tiêu đề.
class DaySection extends StatelessWidget {
  final DayGroup group;
  final Widget Function(BuildContext context, TransactionItem item) itemBuilder;

  const DaySection({super.key, required this.group, required this.itemBuilder});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final empty = group.isEmpty;
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              formatDayHeader(group.day),
              style: (empty ? text.bodyMedium : text.titleSmall)?.copyWith(
                color: empty ? scheme.onSurfaceVariant : null,
              ),
            ),
          ),
          if (!empty)
            Text(
              formatMoney(group.total),
              style: text.titleSmall?.copyWith(color: scheme.primary),
            ),
        ],
      ),
    );

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      elevation: 0,
      color: empty ? scheme.surfaceContainerLow : scheme.surfaceContainer,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          if (!empty) const Divider(height: 1),
          for (final t in group.transactions) itemBuilder(context, t),
        ],
      ),
    );
  }
}
