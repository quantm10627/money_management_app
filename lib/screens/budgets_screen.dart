import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/budget.dart';
import '../providers/budgets_provider.dart';
import '../utils/formatters.dart';
import '../widgets/budget_progress.dart';
import 'budget_form_screen.dart';

/// Nội dung tab Ngân sách (không có Scaffold, khung app cung cấp AppBar).
/// Cần [BudgetsProvider] ở phía trên trong cây widget.
class BudgetsScreen extends StatefulWidget {
  const BudgetsScreen({super.key});

  @override
  State<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends State<BudgetsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<BudgetsProvider>().load();
    });
  }

  Future<void> _openForm([Budget? budget]) {
    final provider = context.read<BudgetsProvider>();
    return Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => ChangeNotifierProvider.value(
          value: provider,
          child: BudgetFormScreen(budget: budget),
        ),
      ),
    );
  }

  Future<void> _delete(Budget budget) async {
    final provider = context.read<BudgetsProvider>();
    if (!await confirmDeleteBudget(context)) return;
    await provider.delete(budget.id!);
  }

  Future<void> _copyPrevious() async {
    final messenger = ScaffoldMessenger.of(context);
    final count = await context.read<BudgetsProvider>().copyPreviousMonth();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            count > 0
                ? 'Đã sao chép $count hạn mức từ tháng trước'
                : 'Tháng trước chưa có hạn mức (hoặc đã sao chép hết)',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BudgetsProvider>();
    final statuses = provider.statuses;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                tooltip: 'Tháng trước',
                onPressed: provider.previousMonth,
              ),
              Expanded(
                child: Text(
                  formatMonthLabel(provider.month),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                tooltip: 'Tháng sau',
                onPressed: provider.nextMonth,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              FilledButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Thêm hạn mức'),
                // Luôn bấm được: hết loại có sẵn thì vẫn tự tạo được loại mới.
                onPressed: () => _openForm(),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.copy_all_outlined),
                label: const Text('Sao chép hạn mức tháng trước'),
                onPressed: _copyPrevious,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: statuses.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      provider.loading
                          ? 'Đang tải...'
                          : 'Chưa đặt hạn mức nào cho tháng này.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                  itemCount: statuses.length,
                  itemBuilder: (context, i) {
                    final s = statuses[i];
                    return BudgetProgress(
                      key: ValueKey(s.budget.id),
                      status: s,
                      category: provider.categoryById(s.budget.categoryId),
                      onTap: () => _openForm(s.budget),
                      onLongPress: () => _delete(s.budget),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
