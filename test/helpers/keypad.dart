import 'package:expense_app/widgets/money_keypad.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Gõ [keys] trên bàn phím số (mở bàn phím bằng cách bấm ô [fieldKey] nếu
/// chưa mở). Mỗi ký tự là một phím: chữ số, `+ - * /`, `C` (xóa hết),
/// `<` (xóa một ký tự), `=` (nút ✓/=). Viết `000` để bấm phím 000.
Future<void> typeOnKeypad(
  WidgetTester tester,
  String keys, {
  Key fieldKey = const Key('amountField'),
}) async {
  if (find.byType(MoneyKeypad).evaluate().isEmpty) {
    await tester.ensureVisible(find.byKey(fieldKey));
    await tester.tap(find.byKey(fieldKey));
    await tester.pump();
  }
  var rest = keys;
  while (rest.isNotEmpty) {
    final String name;
    if (rest.startsWith('000')) {
      name = '000';
      rest = rest.substring(3);
    } else {
      name = switch (rest[0]) {
        '+' => 'plus',
        '-' => 'minus',
        '*' => 'times',
        '/' => 'divide',
        'C' => 'clear',
        '<' => 'backspace',
        '=' => 'done',
        final d => d,
      };
      rest = rest.substring(1);
    }
    await tester.tap(find.byKey(Key('keypad-$name')));
    await tester.pump();
  }
}

/// Cuộn tới rồi bấm.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
}

/// Chờ các hiệu ứng hẹn giờ (thanh cuộn iOS mờ dần sau khi cuộn) chạy xong,
/// để test không kết thúc khi còn Timer.
Future<void> waitForScrollbarFade(WidgetTester tester) =>
    tester.pump(const Duration(seconds: 3));
