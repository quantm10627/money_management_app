import 'package:material_ui/material_ui.dart';

import '../utils/amount_expression.dart';
import '../utils/formatters.dart';

/// Ô hiển thị số tiền nhập bằng [MoneyKeypad] (không mở bàn phím hệ thống).
/// Là một `FormField` nên `Form.validate()` kiểm tra được: trống → "Nhập
/// số tiền", ≤ 0 → "Số tiền phải lớn hơn 0". Khi biểu thức có phép tính thì
/// hiện thêm kết quả tạm `= 1.500.000đ`.
class AmountField extends StatefulWidget {
  final AmountExpression expression;

  /// Bàn phím đang mở cho ô này (viền đậm như ô đang focus).
  final bool active;
  final VoidCallback onTap;
  final String label;
  final TextStyle? style;

  const AmountField({
    super.key,
    required this.expression,
    required this.active,
    required this.onTap,
    this.label = 'Số tiền',
    this.style,
  });

  @override
  State<AmountField> createState() => _AmountFieldState();
}

class _AmountFieldState extends State<AmountField> {
  final _fieldKey = GlobalKey<FormFieldState<void>>();

  @override
  void initState() {
    super.initState();
    widget.expression.addListener(_onChanged);
  }

  @override
  void didUpdateWidget(AmountField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expression != widget.expression) {
      oldWidget.expression.removeListener(_onChanged);
      widget.expression.addListener(_onChanged);
    }
  }

  @override
  void dispose() {
    widget.expression.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    final field = _fieldKey.currentState;
    // Đã báo lỗi thì kiểm tra lại ngay khi người dùng sửa.
    if (field != null && field.hasError) {
      field.validate();
    } else {
      setState(() {});
    }
  }

  String? _validate(void _) {
    final amount = widget.expression.value;
    if (widget.expression.isEmpty) return 'Nhập số tiền';
    if (amount == null) return 'Số tiền không hợp lệ';
    if (amount <= 0) return 'Số tiền phải lớn hơn 0';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.expression;
    final style = widget.style ?? Theme.of(context).textTheme.headlineSmall;
    return FormField<void>(
      key: _fieldKey,
      validator: _validate,
      builder: (field) {
        final preview = e.hasPendingOperation ? e.value : null;
        return InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(4),
          child: InputDecorator(
            isFocused: widget.active,
            isEmpty: e.isEmpty,
            decoration: InputDecoration(
              labelText: widget.label,
              suffixText: 'đ',
              border: const OutlineInputBorder(),
              errorText: field.errorText,
              helperText: preview == null ? null : '= ${formatMoney(preview)}',
            ),
            child: Text(
              e.display,
              style: style,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        );
      },
    );
  }
}
