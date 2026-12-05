import 'package:flutter/foundation.dart';

import 'formatters.dart';

/// Phép tính trên bàn phím số.
enum AmountOperator {
  plus('+'),
  minus('−'),
  times('×'),
  divide('÷');

  final String symbol;
  const AmountOperator(this.symbol);

  bool get _highPrecedence => this == times || this == divide;
}

/// Biểu thức số tiền nhập bằng bàn phím số (kiểu Money Lover): các số nguyên
/// VND xen kẽ phép `+ − × ÷`. `×`, `÷` được tính trước; chia làm tròn đến
/// đồng gần nhất. Mọi số và kết quả tối đa [maxDigits] chữ số.
class AmountExpression extends ChangeNotifier {
  static const maxDigits = 15;
  static final BigInt _maxValue = BigInt.parse('9' * maxDigits);

  /// Các số, luôn nhiều hơn [_operators] đúng một phần tử; số cuối có thể
  /// rỗng (vừa bấm phép tính, chưa gõ số).
  final List<String> _operands = [''];
  final List<AmountOperator> _operators = [];

  AmountExpression([int? initial]) {
    if (initial != null && initial > 0) _operands[0] = '$initial';
  }

  bool get isEmpty => _operators.isEmpty && _operands.first.isEmpty;

  /// Đang có phép tính chưa ra kết quả (nút ✓ đổi thành `=`).
  bool get hasPendingOperation => _operators.isNotEmpty;

  /// Gõ chữ số `0`–`9` hoặc `000`.
  void inputDigits(String digits) {
    assert(RegExp(r'^[0-9]+$').hasMatch(digits));
    final current = _operands.last;
    var next = (current + digits).replaceFirst(RegExp(r'^0+'), '');
    if (next.length > maxDigits) return;
    if (next == current) return;
    _operands[_operands.length - 1] = next;
    notifyListeners();
  }

  /// Bấm phép tính. Chưa có số nào thì bỏ qua; vừa bấm phép khác thì thay.
  void inputOperator(AmountOperator op) {
    if (_operands.last.isEmpty) {
      if (_operators.isEmpty) return;
      _operators[_operators.length - 1] = op;
    } else {
      _operators.add(op);
      _operands.add('');
    }
    notifyListeners();
  }

  /// Xóa một ký tự cuối (chữ số hoặc phép tính).
  void backspace() {
    final current = _operands.last;
    if (current.isNotEmpty) {
      _operands[_operands.length - 1] = current.substring(
        0,
        current.length - 1,
      );
    } else if (_operators.isNotEmpty) {
      _operators.removeLast();
      _operands.removeLast();
    } else {
      return;
    }
    notifyListeners();
  }

  void clear() {
    if (isEmpty) return;
    _operands
      ..clear()
      ..add('');
    _operators.clear();
    notifyListeners();
  }

  /// Đặt lại thành một số (null hoặc ≤ 0 là trống).
  void setValue(int? value) {
    _operands
      ..clear()
      ..add(value != null && value > 0 ? '$value' : '');
    _operators.clear();
    notifyListeners();
  }

  /// Giá trị của biểu thức (phép tính treo ở cuối bị bỏ qua). Null khi trống,
  /// chia cho 0 hoặc kết quả vượt [maxDigits] chữ số. Có thể ≤ 0.
  int? get value {
    final operands = [
      for (final o in _operands)
        if (o.isNotEmpty) BigInt.parse(o),
    ];
    if (operands.isEmpty) return null;
    final operators = _operators.take(operands.length - 1).toList();

    // Lượt 1: × và ÷. Lượt 2: + và −.
    final terms = <BigInt>[operands.first];
    final signs = <AmountOperator>[];
    for (var i = 0; i < operators.length; i++) {
      final op = operators[i];
      final rhs = operands[i + 1];
      if (op._highPrecedence) {
        if (op == AmountOperator.divide) {
          if (rhs == BigInt.zero) return null;
          terms.last = _divideRounded(terms.last, rhs);
        } else {
          terms.last *= rhs;
        }
      } else {
        signs.add(op);
        terms.add(rhs);
      }
    }
    var result = terms.first;
    for (var i = 0; i < signs.length; i++) {
      result = signs[i] == AmountOperator.plus
          ? result + terms[i + 1]
          : result - terms[i + 1];
    }
    if (result.abs() > _maxValue) return null;
    return result.toInt();
  }

  /// Bấm `=`: thay biểu thức bằng kết quả. Kết quả không dương hoặc không
  /// tính được thì giữ nguyên biểu thức. Trả về true nếu đã thay.
  bool evaluate() {
    if (!hasPendingOperation) return false;
    final result = value;
    if (result == null || result <= 0) return false;
    setValue(result);
    return true;
  }

  /// Chuỗi hiển thị: `1.000.000 + 50.000`.
  String get display {
    final buffer = StringBuffer();
    for (var i = 0; i < _operands.length; i++) {
      final o = _operands[i];
      if (o.isNotEmpty) buffer.write(formatThousands(int.parse(o)));
      if (i < _operators.length) {
        buffer.write(' ${_operators[i].symbol} ');
      }
    }
    return buffer.toString().trimRight();
  }

  static BigInt _divideRounded(BigInt a, BigInt b) {
    // a, b ≥ 0 trong thực tế (số nhập không âm, phép trừ tính sau).
    final q = a ~/ b;
    final r = a.remainder(b);
    return r * BigInt.two >= b ? q + BigInt.one : q;
  }
}
