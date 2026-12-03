import 'package:flutter/services.dart';

import 'formatters.dart';

/// Định dạng ô nhập tiền khi gõ: chỉ giữ chữ số, thêm dấu chấm ngăn cách
/// hàng nghìn (`1000000` → `1.000.000`). Con trỏ được giữ sau đúng số chữ số
/// đứng trước nó.
class MoneyInputFormatter extends TextInputFormatter {
  /// Giới hạn số chữ số để không vượt quá kiểu int.
  static const maxDigits = 15;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    digits = digits.replaceFirst(RegExp(r'^0+'), '');
    if (digits.length > maxDigits) return oldValue;
    if (digits.isEmpty) return const TextEditingValue();

    final cursor = newValue.selection.isValid
        ? newValue.selection.baseOffset.clamp(0, newValue.text.length)
        : newValue.text.length;
    final digitsBeforeCursor = newValue.text
        .substring(0, cursor)
        .replaceAll(RegExp(r'[^0-9]'), '')
        .length;
    // Số chữ số trước con trỏ sau khi bỏ số 0 ở đầu.
    final leadingZeros =
        newValue.text.replaceAll(RegExp(r'[^0-9]'), '').length - digits.length;
    final keep = (digitsBeforeCursor - leadingZeros).clamp(0, digits.length);

    final text = formatThousands(int.parse(digits));
    var offset = 0;
    var seen = 0;
    while (offset < text.length && seen < keep) {
      if (text[offset] != '.') seen++;
      offset++;
    }
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
