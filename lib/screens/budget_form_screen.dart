import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/budget.dart';
import '../models/category.dart';
import '../providers/budgets_provider.dart';
import '../utils/amount_expression.dart';
import '../utils/formatters.dart';
import '../widgets/amount_field.dart';
import '../widgets/money_keypad.dart';
import 'category_form_screen.dart';

/// Form thêm/sửa hạn mức cho một loại trong tháng đang chọn của
/// [BudgetsProvider]. Pop với `true` khi đã lưu hoặc xóa.
///
/// Chọn loại bằng chip; nhóm "Khác" gồm loại "Khác", các loại người dùng tự
/// tạo và chip "Tự tạo" (mở [CategoryFormScreen]). Chọn loại xong thì bàn
/// phím số mở để nhập hạn mức.
class BudgetFormScreen extends StatefulWidget {
  /// Hạn mức cần sửa; null là thêm mới.
  final Budget? budget;

  const BudgetFormScreen({super.key, this.budget});

  @override
  State<BudgetFormScreen> createState() => _BudgetFormScreenState();
}

class _BudgetFormScreenState extends State<BudgetFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final AmountExpression _amount;
  int? _categoryId;
  bool _saving = false;
  bool _keypadOpen = false;

  /// Chụp lại khi mở form để danh sách không đổi khi provider tải lại.
  late final DateTime _month;
  late final List<Category> _options;

  bool get _editing => widget.budget != null;

  @override
  void initState() {
    super.initState();
    final b = widget.budget;
    _amount = AmountExpression(b?.limitAmount);
    _categoryId = b?.categoryId;
    final provider = context.read<BudgetsProvider>();
    _month = b == null ? provider.month : parseMonthKey(b.month);
    _options = b == null
        ? provider.categoriesWithoutBudget
        : [?provider.categoryById(b.categoryId)];
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _setKeypad(bool open) {
    if (open == _keypadOpen) return;
    setState(() => _keypadOpen = open);
  }

  void _select(int categoryId, FormFieldState<int> field) {
    setState(() => _categoryId = categoryId);
    field.didChange(categoryId);
    // Chọn loại xong thì nhập số tiền ngay.
    if (_amount.isEmpty) _setKeypad(true);
  }

  Future<void> _createCategory(FormFieldState<int> field) async {
    _setKeypad(false);
    final provider = context.read<BudgetsProvider>();
    final created = await Navigator.of(context).push<Category>(
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: provider,
          child: const CategoryFormScreen(),
        ),
      ),
    );
    if (created == null || !mounted) return;
    setState(() => _options.add(created));
    _select(created.id, field);
    _setKeypad(true);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final provider = context.read<BudgetsProvider>();
    setState(() => _saving = true);
    final existing = widget.budget;
    await provider.save(
      Budget(
        id: existing?.id,
        categoryId: _categoryId!,
        month: existing?.month ?? monthKey(_month),
        limitAmount: _amount.value!,
      ),
    );
    if (mounted) Navigator.of(context).pop(true);
  }

  Future<void> _delete() async {
    final ok = await confirmDeleteBudget(context);
    if (!ok || !mounted) return;
    setState(() => _saving = true);
    await context.read<BudgetsProvider>().delete(widget.budget!.id!);
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_keypadOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _setKeypad(false);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_editing ? 'Sửa hạn mức' : 'Thêm hạn mức'),
          actions: [
            if (_editing)
              IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: 'Xóa hạn mức',
                onPressed: _saving ? null : _delete,
              ),
          ],
        ),
        body: Column(
          children: [
            Expanded(child: _buildForm(context)),
            if (_keypadOpen)
              MoneyKeypad(expression: _amount, onDone: () => _setKeypad(false)),
          ],
        ),
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Form(
      key: _formKey,
      // Dựng hết một lần (không dùng ListView) để Form.validate() thấy mọi ô.
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(formatMonthLabel(_month), style: text.titleMedium),
            const SizedBox(height: 16),
            Text('Loại ngân sách', style: text.titleSmall),
            const SizedBox(height: 8),
            FormField<int>(
              initialValue: _categoryId,
              validator: (_) =>
                  _categoryId == null ? 'Chọn loại ngân sách' : null,
              builder: _buildCategoryPicker,
            ),
            const SizedBox(height: 20),
            AmountField(
              key: const Key('budget_amount'),
              label: 'Hạn mức',
              expression: _amount,
              active: _keypadOpen,
              onTap: () => _setKeypad(true),
            ),
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('budget_save'),
              onPressed: _saving ? null : _save,
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('Lưu'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryPicker(FormFieldState<int> field) {
    final theme = Theme.of(context);
    Widget chip(Category c) => ChoiceChip(
      key: Key('budget-category-${c.id}'),
      avatar: Icon(c.iconData, size: 18),
      label: Text(c.name),
      selected: _categoryId == c.id,
      onSelected: _editing ? null : (_) => _select(c.id, field),
    );

    // Nhóm "Khác": loại "Khác" (id cuối của seed) và các loại tự tạo.
    bool inOther(Category c) => c.id >= kSeedCategoryCount;
    final main = _options.where((c) => !inOther(c)).toList();
    final other = _options.where(inOther).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (main.isNotEmpty)
          Wrap(spacing: 8, runSpacing: 8, children: main.map(chip).toList()),
        if (!_editing || other.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Khác',
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ...other.map(chip),
              if (!_editing)
                ActionChip(
                  key: const Key('budget_custom'),
                  avatar: const Icon(Icons.add, size: 18),
                  label: const Text('Tự tạo'),
                  onPressed: () => _createCategory(field),
                ),
            ],
          ),
        ],
        if (field.hasError)
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 12),
            child: Text(
              field.errorText!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
      ],
    );
  }
}

/// Hộp thoại xác nhận xóa hạn mức. Trả về true nếu người dùng đồng ý.
Future<bool> confirmDeleteBudget(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Xóa hạn mức?'),
      content: const Text('Hạn mức của loại này trong tháng sẽ bị xóa.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Xóa'),
        ),
      ],
    ),
  );
  return ok ?? false;
}
