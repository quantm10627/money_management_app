import 'package:material_ui/material_ui.dart';

import '../models/budget.dart';
import '../models/category.dart';
import '../utils/formatters.dart';

/// Màu cảnh báo (80%–100%).
const Color kBudgetWarningColor = Color(0xFFF59E0B);

/// Màu thanh tiến độ theo mức chi.
Color budgetLevelColor(BuildContext context, BudgetLevel level) {
  final scheme = Theme.of(context).colorScheme;
  return switch (level) {
    BudgetLevel.normal => scheme.primary,
    BudgetLevel.warning => kBudgetWarningColor,
    BudgetLevel.over => scheme.error,
  };
}

/// Thẻ ngân sách của một loại: tên, đã chi / hạn mức, còn lại hoặc vượt.
class BudgetProgress extends StatelessWidget {
  final BudgetStatus status;
  final Category? category;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const BudgetProgress({
    super.key,
    required this.status,
    this.category,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = budgetLevelColor(context, status.level);
    final over = status.level == BudgetLevel.over;
    final remainingText = over
        ? 'Vượt ${formatMoney(-status.remaining)}'
        : 'Còn lại ${formatMoney(status.remaining)}';

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(category?.iconData ?? Icons.category, color: color),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      category?.name ?? 'Loại #${status.budget.categoryId}',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  Text(
                    '${formatMoney(status.spent)} / '
                    '${formatMoney(status.budget.limitAmount)}',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: status.ratio.clamp(0.0, 1.0),
                  minHeight: 8,
                  color: color,
                  backgroundColor: color.withValues(alpha: 0.2),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                remainingText,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: over ? theme.colorScheme.error : null,
                  fontWeight: over ? FontWeight.bold : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
