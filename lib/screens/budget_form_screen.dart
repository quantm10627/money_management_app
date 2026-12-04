import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/budget.dart';
import '../models/category.dart';
import '../providers/budgets_provider.dart';
import '../utils/formatters.dart';

/// Form thêm/sửa hạn mức cho một loại trong tháng đang chọn của
/// [BudgetsProvider]. Pop với `true` khi đã lưu hoặc xóa.
class BudgetFormScreen extends StatefulWidget {
  /// Hạn mức cần sửa; null là thêm mới.
  final Budget? budget;

  const BudgetFormScreen({super.key, this.budget});

  @override
  State<BudgetFormScreen> createState() => _BudgetFormScreenState();
}

class _BudgetFormScreenState extends State<BudgetFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount;
  int? _categoryId;
  bool _saving = false;

  /// Chụp lại khi mở form để danh sách không đổi khi provider tải lại.
  late final DateTime _month;
  late final List<Category> _options;

  bool get _editing => widget.budget != null;

  @override
  void initState() {
    super.initState();
    final b = widget.budget;
    _amount = TextEditingController(
      text: b == null ? '' : formatThousands(b.limitAmount),
    );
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
        limitAmount: parseMoney(_amount.text)!,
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
    final month = _month;
    final options = _options;

    return Scaffold(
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
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              formatMonthLabel(month),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            if (!_editing && options.isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: 16),
                child: Text(
                  'Tất cả loại dịch vụ đã có hạn mức trong tháng này.',
                ),
              ),
            DropdownButtonFormField<int>(
              key: const Key('budget_category'),
              initialValue: _categoryId,
              decoration: const InputDecoration(
                labelText: 'Loại dịch vụ',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final c in options)
                  DropdownMenuItem(
                    value: c.id,
                    child: Row(
                      children: [
                        Icon(c.iconData, size: 20),
                        const SizedBox(width: 8),
                        Text(c.name),
                      ],
                    ),
                  ),
              ],
              onChanged: _editing
                  ? null
                  : (v) => setState(() => _categoryId = v),
              validator: (v) => v == null ? 'Chọn loại dịch vụ' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('budget_amount'),
              controller: _amount,
              keyboardType: TextInputType.number,
              inputFormatters: [_ThousandsInputFormatter()],
              decoration: const InputDecoration(
                labelText: 'Hạn mức',
                suffixText: 'đ',
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                final amount = parseMoney(v ?? '');
                if (amount == null || amount <= 0) {
                  return 'Nhập hạn mức lớn hơn 0';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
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

/// Chỉ giữ chữ số và tự thêm dấu chấm ngăn cách hàng nghìn khi gõ.
class _ThousandsInputFormatter extends TextInputFormatter {
  static const _maxDigits = 15;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    digits = digits.replaceFirst(RegExp(r'^0+'), '');
    if (digits.isEmpty) return const TextEditingValue();
    if (digits.length > _maxDigits) return oldValue;
    final text = formatThousands(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
