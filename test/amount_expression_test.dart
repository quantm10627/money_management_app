import 'package:expense_app/utils/amount_expression.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  AmountExpression typed(List<Object> keys) {
    final e = AmountExpression();
    for (final k in keys) {
      if (k is AmountOperator) {
        e.inputOperator(k);
      } else {
        e.inputDigits(k as String);
      }
    }
    return e;
  }

  const plus = AmountOperator.plus;
  const minus = AmountOperator.minus;
  const times = AmountOperator.times;
  const divide = AmountOperator.divide;

  test('trống: value null, display rỗng', () {
    final e = AmountExpression();
    expect(e.isEmpty, isTrue);
    expect(e.value, isNull);
    expect(e.display, '');
  });

  test('gõ số và 000, tự thêm dấu chấm', () {
    final e = typed(['1', '000', '000']);
    expect(e.display, '1.000.000');
    expect(e.value, 1000000);
  });

  test('bỏ số 0 ở đầu, 000 khi trống không làm gì', () {
    final e = typed(['0', '000', '0']);
    expect(e.isEmpty, isTrue);
    e.inputDigits('5');
    e.inputDigits('0');
    expect(e.value, 50);
  });

  test('giới hạn 15 chữ số', () {
    final e = typed(['1' * 15]);
    e.inputDigits('2');
    expect(e.display.replaceAll('.', ''), '1' * 15);
  });

  test('phép tính: × ÷ tính trước + −', () {
    expect(typed(['100', plus, '50', times, '2']).value, 200);
    expect(typed(['1000', minus, '200', divide, '4']).value, 950);
    expect(typed(['10', divide, '3']).value, 3);
    expect(typed(['20', divide, '3']).value, 7); // 6,67 làm tròn
  });

  test('phép treo ở cuối bị bỏ qua khi tính', () {
    final e = typed(['500', plus]);
    expect(e.display, '500 +');
    expect(e.value, 500);
    expect(e.hasPendingOperation, isTrue);
  });

  test('bấm phép liên tiếp thì thay phép trước; chưa có số thì bỏ qua', () {
    final e = typed([plus]);
    expect(e.isEmpty, isTrue);
    e
      ..inputDigits('9')
      ..inputOperator(plus)
      ..inputOperator(times);
    expect(e.display, '9 ×');
  });

  test('không gõ được số 0 đứng riêng nên không chia cho 0', () {
    final e = typed(['5', divide, '0']);
    expect(e.display, '5 ÷');
    expect(e.value, 5);
  });

  test('tràn số thì value null, evaluate giữ nguyên biểu thức', () {
    final big = typed(['9' * 15, times, '10']);
    expect(big.value, isNull);
    expect(big.evaluate(), isFalse);
    expect(big.hasPendingOperation, isTrue);
  });

  test('evaluate thay biểu thức bằng kết quả', () {
    final e = typed(['1', '000', '000', plus, '500', '000']);
    expect(e.display, '1.000.000 + 500.000');
    expect(e.evaluate(), isTrue);
    expect(e.display, '1.500.000');
    expect(e.hasPendingOperation, isFalse);
  });

  test('kết quả ≤ 0 thì không evaluate nhưng value vẫn báo', () {
    final e = typed(['100', minus, '300']);
    expect(e.value, -200);
    expect(e.evaluate(), isFalse);
  });

  test('backspace xóa chữ số rồi đến phép tính', () {
    final e = typed(['12', plus, '3']);
    e.backspace();
    expect(e.display, '12 +');
    e.backspace();
    expect(e.display, '12');
    e
      ..backspace()
      ..backspace()
      ..backspace();
    expect(e.isEmpty, isTrue);
  });

  test('clear, setValue và giá trị ban đầu', () {
    final e = AmountExpression(150000);
    expect(e.display, '150.000');
    e.clear();
    expect(e.isEmpty, isTrue);
    e.setValue(2000);
    expect(e.value, 2000);
    expect(AmountExpression(0).isEmpty, isTrue);
  });

  test('báo listener khi đổi, không báo khi không đổi', () {
    final e = AmountExpression();
    var count = 0;
    e.addListener(() => count++);
    e.inputDigits('0'); // không đổi
    e.backspace(); // không đổi
    e.clear(); // không đổi
    expect(count, 0);
    e.inputDigits('1');
    expect(count, 1);
  });
}
