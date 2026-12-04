import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../models/transaction_item.dart';
import '../utils/formatters.dart';
import '../utils/money_input_formatter.dart';

/// Form thêm/sửa giao dịch. Màn này **không ghi DB**: bấm Lưu sẽ `pop` kèm
/// [TransactionItem] kết quả, nơi gọi tự lưu.
///
/// - [existing]: sửa giao dịch đã có (giữ nguyên `id` và `source`).
/// - [prefill]: giao dịch mới có sẵn số tiền / thời gian / nguồn (luồng
///   thông báo ngân hàng). `categoryId` của prefill chỉ được chọn sẵn nếu
///   có trong [categories].
class TransactionFormScreen extends StatefulWidget {
  final List<Category> categories;
  final TransactionItem? existing;
  final TransactionItem? prefill;

  /// Đồng hồ cho giá trị mặc định "bây giờ" (test truyền giờ cố định).
  final DateTime Function()? clock;

  const TransactionFormScreen({
    super.key,
    required this.categories,
    this.existing,
    this.prefill,
    this.clock,
  });

  bool get isEdit => existing != null;

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount;
  late final TextEditingController _note;
  int? _categoryId;
  late DateTime _dateTime;

  DateTime _now() => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    final base = widget.existing ?? widget.prefill;
    final amount = base?.amount;
    _amount = TextEditingController(
      text: amount != null && amount > 0 ? formatThousands(amount) : '',
    );
    _note = TextEditingController(text: base?.note ?? '');
    final catId = base?.categoryId;
    _categoryId = widget.categories.any((c) => c.id == catId) ? catId : null;
    _dateTime = base?.createdAt ?? _now();
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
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
    final base = widget.existing ?? widget.prefill;
    final result = TransactionItem(
      id: widget.existing?.id,
      amount: parseMoney(_amount.text)!,
      categoryId: _categoryId!,
      note: note.isEmpty ? null : note,
      createdAt: _dateTime,
      source: base?.source ?? TransactionSource.manual,
    );
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEdit ? 'Sửa giao dịch' : 'Thêm giao dịch'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              key: const Key('amountField'),
              controller: _amount,
              autofocus: !widget.isEdit && widget.prefill == null,
              keyboardType: TextInputType.number,
              inputFormatters: [MoneyInputFormatter()],
              style: text.headlineSmall,
              decoration: const InputDecoration(
                labelText: 'Số tiền',
                suffixText: 'đ',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final amount = parseMoney(value ?? '');
                if (amount == null) return 'Nhập số tiền';
                if (amount <= 0) return 'Số tiền phải lớn hơn 0';
                return null;
              },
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
