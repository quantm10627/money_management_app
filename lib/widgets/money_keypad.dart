import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../utils/amount_expression.dart';

/// Bàn phím số nhập tiền (kiểu Money Lover), đặt ở đáy form thay cho bàn
/// phím hệ thống:
///
/// ```
///  C   ÷   ×  | ⌫
///  7   8   9  | −
///  4   5   6  | +
///  1   2   3  | ✓ / =
///  0 (rộng) 000 |
/// ```
///
/// Nút cuối là `=` khi đang có phép tính (bấm để ra kết quả), còn lại là ✓
/// (gọi [onDone]).
/// Nút Back có chỉ đóng bàn phím (thay vì thoát form) hay không.
///
/// Chỉ trên Android (nút Back hệ thống). Trên iOS không chặn, vì chặn pop sẽ
/// khóa luôn thao tác vuốt từ mép trái để quay lại.
bool keypadInterceptsBack(BuildContext context, {required bool keypadOpen}) =>
    keypadOpen && Theme.of(context).platform == TargetPlatform.android;

class MoneyKeypad extends StatelessWidget {
  final AmountExpression expression;
  final VoidCallback onDone;

  static const double keyHeight = 52;

  const MoneyKeypad({
    super.key,
    required this.expression,
    required this.onDone,
  });

  void _press(VoidCallback action) {
    HapticFeedback.selectionClick();
    action();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget digit(String d, {int flex = 1}) => _Key(
      key: Key('keypad-$d'),
      flex: flex,
      color: scheme.surface,
      onPressed: () => _press(() => expression.inputDigits(d)),
      child: Text(d),
    );
    Widget op(AmountOperator o, String name) => _Key(
      key: Key('keypad-$name'),
      color: scheme.secondaryContainer,
      foreground: scheme.onSecondaryContainer,
      onPressed: () => _press(() => expression.inputOperator(o)),
      child: Text(o.symbol),
    );

    final left = Column(
      children: [
        _row([
          _Key(
            key: const Key('keypad-clear'),
            color: scheme.secondaryContainer,
            foreground: scheme.onSecondaryContainer,
            onPressed: () => _press(expression.clear),
            child: const Text('C'),
          ),
          op(AmountOperator.divide, 'divide'),
          op(AmountOperator.times, 'times'),
        ]),
        _row([digit('7'), digit('8'), digit('9')]),
        _row([digit('4'), digit('5'), digit('6')]),
        _row([digit('1'), digit('2'), digit('3')]),
        _row([digit('0', flex: 2), digit('000')]),
      ],
    );

    final right = Column(
      children: [
        _row([
          _Key(
            key: const Key('keypad-backspace'),
            color: scheme.secondaryContainer,
            foreground: scheme.onSecondaryContainer,
            onPressed: () => _press(expression.backspace),
            child: const Icon(Icons.backspace_outlined, size: 22),
          ),
        ]),
        _row([op(AmountOperator.minus, 'minus')]),
        _row([op(AmountOperator.plus, 'plus')]),
        SizedBox(
          height: keyHeight * 2,
          child: Row(
            children: [
              // Chỉ nút này phụ thuộc biểu thức (✓ hay =).
              ListenableBuilder(
                listenable: expression,
                builder: (context, _) {
                  final pending = expression.hasPendingOperation;
                  return _Key(
                    key: const Key('keypad-done'),
                    color: scheme.primary,
                    foreground: scheme.onPrimary,
                    onPressed: () => _press(() {
                      if (pending) {
                        expression.evaluate();
                      } else {
                        onDone();
                      }
                    }),
                    child: pending
                        ? const Text('=')
                        : const Icon(Icons.check, size: 28),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );

    return Material(
      color: scheme.surfaceContainerHigh,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 3, child: left),
              Expanded(child: right),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _row(List<Widget> keys) => SizedBox(
    height: keyHeight,
    child: Row(children: keys),
  );
}

class _Key extends StatelessWidget {
  final int flex;
  final Color color;
  final Color? foreground;
  final VoidCallback onPressed;
  final Widget child;

  const _Key({
    super.key,
    this.flex = 1,
    required this.color,
    this.foreground,
    required this.onPressed,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final fg = foreground ?? Theme.of(context).colorScheme.onSurface;
    return Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Material(
          color: color,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onPressed,
            child: Center(
              child: IconTheme.merge(
                data: IconThemeData(color: fg),
                child: DefaultTextStyle.merge(
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w500,
                    color: fg,
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
