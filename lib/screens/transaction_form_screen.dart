import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../models/transaction_item.dart';
import '../utils/amount_expression.dart';
import '../utils/formatters.dart';
import '../widgets/amount_field.dart';
import '../widgets/money_keypad.dart';

/// Form thêm/sửa giao dịch. Màn này **không ghi DB**: bấm Lưu sẽ `pop` kèm
/// [TransactionItem] kết quả, nơi gọi tự lưu.
///
/// - [existing]: sửa giao dịch đã có (giữ nguyên `id`).
class TransactionFormScreen extends StatefulWidget {
  final List<Category> categories;
  final TransactionItem? existing;

  /// Đồng hồ cho giá trị mặc định "bây giờ" (test truyền giờ cố định).
  final DateTime Function()? clock;

  const TransactionFormScreen({
    super.key,
    required this.categories,
    this.existing,
    this.clock,
  });

  bool get isEdit => existing != null;

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final AmountExpression _amount;
  late final TextEditingController _note;
  final _noteFocus = FocusNode();

  /// Bàn phím số đang mở. Thêm mới thì mở sẵn để gõ tiền ngay.
  late bool _keypadOpen;
  int? _categoryId;
  late DateTime _dateTime;

  DateTime _now() => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    final base = widget.existing;
    final amount = base?.amount;
    _amount = AmountExpression(amount);
    _keypadOpen = !widget.isEdit;
    _note = TextEditingController(text: base?.note ?? '');
    _noteFocus.addListener(() {
      if (_noteFocus.hasFocus) _setKeypad(false);
    });
    final catId = base?.categoryId;
    _categoryId = widget.categories.any((c) => c.id == catId) ? catId : null;
    _dateTime = base?.createdAt ?? _now();
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    _noteFocus.dispose();
    super.dispose();
  }

  void _setKeypad(bool open) {
    if (open == _keypadOpen) return;
    if (open) FocusScope.of(context).unfocus();
    setState(() => _keypadOpen = open);
  }

  Future<void> _pickDate() async {
    _setKeypad(false);
    final now = _now();
    final last = _dateTime.isAfter(now) ? _dateTime : now;
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateTime,
      firstDate: DateTime(2000),
      lastDate: last,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dateTime = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _dateTime.hour,
        _dateTime.minute,
      );
    });
  }

  Future<void> _pickTime() async {
    _setKeypad(false);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dateTime),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dateTime = DateTime(
        _dateTime.year,
        _dateTime.month,
        _dateTime.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final note = _note.text.trim();
    final result = TransactionItem(
      id: widget.existing?.id,
      amount: _amount.value!,
      categoryId: _categoryId!,
      note: note.isEmpty ? null : note,
      createdAt: _dateTime,
    );
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return PopScope(
      // Bàn phím đang mở thì nút Back chỉ đóng bàn phím.
      canPop: !_keypadOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _setKeypad(false);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.isEdit ? 'Sửa giao dịch' : 'Thêm giao dịch'),
        ),
        body: Column(
          children: [
            Expanded(child: _buildForm(text)),
            if (_keypadOpen)
              MoneyKeypad(expression: _amount, onDone: () => _setKeypad(false)),
          ],
        ),
      ),
    );
  }

  Widget _buildForm(TextTheme text) {
    return Form(
      key: _formKey,
      // Không dùng ListView (dựng lười): ô nằm ngoài màn hình sẽ bị gỡ khỏi
      // cây và Form.validate() bỏ qua nó. Form ngắn nên dựng hết một lần.
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AmountField(
              key: const Key('amountField'),
              expression: _amount,
              active: _keypadOpen,
              onTap: () => _setKeypad(true),
            ),
            const SizedBox(height: 20),
            Text('Loại dịch vụ', style: text.titleSmall),
            const SizedBox(height: 8),
            FormField<int>(
              initialValue: _categoryId,
              validator: (_) =>
                  _categoryId == null ? 'Chọn loại dịch vụ' : null,
              builder: (field) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final c in widget.categories)
                        ChoiceChip(
                          key: Key('category-${c.id}'),
                          avatar: Icon(c.iconData, size: 18),
                          label: Text(c.name),
                          selected: _categoryId == c.id,
                          onSelected: (_) {
                            setState(() => _categoryId = c.id);
                            field.didChange(c.id);
                          },
                        ),
                    ],
                  ),
                  if (field.hasError)
                    Padding(
                      padding: const EdgeInsets.only(top: 8, left: 12),
                      child: Text(
                        field.errorText!,
                        style: text.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('dateButton'),
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today, size: 18),
                    label: Text(formatDate(_dateTime)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('timeButton'),
                    onPressed: _pickTime,
                    icon: const Icon(Icons.schedule, size: 18),
                    label: Text(formatTime(_dateTime)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            TextFormField(
              key: const Key('noteField'),
              controller: _note,
              focusNode: _noteFocus,
              textCapitalization: TextCapitalization.sentences,
              maxLines: 2,
              minLines: 1,
              decoration: const InputDecoration(
                labelText: 'Ghi chú (tùy chọn)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('saveButton'),
              onPressed: _save,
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
}
