import 'package:expense_app/utils/money_input_formatter.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final formatter = MoneyInputFormatter();

  TextEditingValue typed(String text, {int? cursor}) => TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: cursor ?? text.length),
  );

  TextEditingValue apply(String oldText, String newText, {int? cursor}) =>
      formatter.formatEditUpdate(
        typed(oldText),
        typed(newText, cursor: cursor),
      );

  test('thêm dấu chấm ngăn cách hàng nghìn', () {
    expect(apply('', '1').text, '1');
    expect(apply('100', '1000').text, '1.000');
    expect(apply('100.000', '100.0000').text, '1.000.000');
    expect(apply('', '1234567').text, '1.234.567');
  });

  test('con trỏ ở cuối khi gõ thêm số', () {
    final v = apply('100.000', '100.0000');
    expect(v.selection.baseOffset, v.text.length);
  });

  test('xóa hết thì rỗng', () {
    expect(apply('1', '').text, '');
  });

  test('bỏ ký tự không phải số và số 0 ở đầu', () {
    expect(apply('', '12a3,4').text, '1.234');
    expect(apply('', '0').text, '');
    expect(apply('', '007000').text, '7.000');
  });

  test('xóa một chữ số ở giữa giữ đúng vị trí con trỏ', () {
    // "1.234.567" xóa chữ số "4" (con trỏ sau "1.23").
    final v = apply('1.234.567', '1.23.567', cursor: 4);
    expect(v.text, '123.567');
    // Trước con trỏ có 3 chữ số "123" → con trỏ ngay sau "123".
    expect(v.selection.baseOffset, 3);
  });

  test('chặn quá 15 chữ số', () {
    final old = typed('999.999.999.999.999');
    final v = formatter.formatEditUpdate(old, typed('999.999.999.999.9999'));
    expect(v, old);
  });
}
