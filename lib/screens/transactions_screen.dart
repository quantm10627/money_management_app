import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/transaction_item.dart';
import '../providers/transactions_provider.dart';
import '../utils/formatters.dart';
import '../widgets/day_section.dart';
import '../widgets/transaction_tile.dart';
import 'transaction_form_screen.dart';

/// Tab Giao dịch: chọn tháng và danh sách ngày của tháng. Không có Scaffold
/// riêng — AppBar và nút `+` do khung app cung cấp (gọi [openAddForm]).
class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  /// Mở form thêm giao dịch mới rồi lưu qua [TransactionsProvider].
  /// [prefill] dùng cho giao dịch từ thông báo ngân hàng.
  static Future<TransactionItem?> openAddForm(
    BuildContext context, {
    TransactionItem? prefill,
  }) async {
    final provider = context.read<TransactionsProvider>();
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (provider.categories.isEmpty) await provider.load();
    if (!context.mounted) return null;
    final result = await Navigator.of(context).push<TransactionItem>(
      MaterialPageRoute(
        builder: (_) => TransactionFormScreen(
          categories: provider.categories,
          prefill: prefill,
          clock: provider.clock,
        ),
      ),
    );
    if (result == null) return null;
    final saved = await provider.add(result);
    messenger?.showSnackBar(const SnackBar(content: Text('Đã thêm giao dịch')));
    return saved;
  }

  /// Mở form sửa giao dịch [item] rồi lưu qua [TransactionsProvider].
  static Future<void> openEditForm(
    BuildContext context,
    TransactionItem item,
  ) async {
    final provider = context.read<TransactionsProvider>();
    final messenger = ScaffoldMessenger.maybeOf(context);
    final result = await Navigator.of(context).push<TransactionItem>(
      MaterialPageRoute(
        builder: (_) => TransactionFormScreen(
          categories: provider.categories,
          existing: item,
          clock: provider.clock,
        ),
      ),
    );
    if (result == null) return;
    await provider.update(result);
    messenger?.showSnackBar(const SnackBar(content: Text('Đã lưu thay đổi')));
  }

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  @override
  void initState() {
    super.initState();
    final provider = context.read<TransactionsProvider>();
    if (!provider.loaded && !provider.loading) {
      // Không gọi notifyListeners trong lúc build.
      Future.microtask(provider.load);
    }
  }

  Future<bool> _confirmDelete(TransactionItem item) async {
    final provider = context.read<TransactionsProvider>();
    final category = provider.categoryOf(item);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa giao dịch?'),
        content: Text(
          '${category?.name ?? 'Giao dịch'} – ${formatMoney(item.amount)} '
          'lúc ${formatTime(item.createdAt)}, ${formatDate(item.createdAt)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  void _delete(TransactionItem item) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    context.read<TransactionsProvider>().delete(item.id!);
    messenger?.showSnackBar(const SnackBar(content: Text('Đã xóa giao dịch')));
  }

  Widget _buildItem(BuildContext context, TransactionItem item) {
    final provider = context.read<TransactionsProvider>();
    final scheme = Theme.of(context).colorScheme;
    return Dismissible(
      key: ValueKey('tx-${item.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        color: scheme.errorContainer,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Icon(Icons.delete_outline, color: scheme.onErrorContainer),
      ),
      confirmDismiss: (_) => _confirmDelete(item),
      onDismissed: (_) => _delete(item),
      child: TransactionTile(
        transaction: item,
        category: provider.categoryOf(item),
        onTap: () => TransactionsScreen.openEditForm(context, item),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransactionsProvider>();
    return Column(
      children: [
        _MonthSelector(provider: provider),
        Expanded(child: _buildList(provider)),
      ],
    );
  }

  Widget _buildList(TransactionsProvider provider) {
    if (!provider.loaded) {
      return const Center(child: CircularProgressIndicator());
    }
    final days = provider.days;
    if (days.isEmpty) {
      return const Center(child: Text('Không có ngày nào để hiển thị'));
    }
    return ListView.builder(
      padding: const EdgeInsets.only(top: 4, bottom: 88),
      itemCount: days.length,
      itemBuilder: (context, i) => DaySection(
        key: ValueKey(days[i].day),
        group: days[i],
        itemBuilder: _buildItem,
      ),
    );
  }
}

class _MonthSelector extends StatelessWidget {
  final TransactionsProvider provider;

  const _MonthSelector({required this.provider});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Row(
        children: [
          IconButton(
            key: const Key('previousMonth'),
            icon: const Icon(Icons.chevron_left),
            tooltip: 'Tháng trước',
            onPressed: provider.previousMonth,
          ),
          Expanded(
            child: Column(
              children: [
                Text(formatMonthLabel(provider.month), style: text.titleMedium),
                Text(
                  'Tổng chi: ${formatMoney(provider.monthTotal)}',
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
          IconButton(
            key: const Key('nextMonth'),
            icon: const Icon(Icons.chevron_right),
            tooltip: 'Tháng sau',
            onPressed: provider.canGoNext ? provider.nextMonth : null,
          ),
        ],
      ),
    );
  }
}
