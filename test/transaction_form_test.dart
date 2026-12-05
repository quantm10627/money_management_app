import 'package:expense_app/data/app_database.dart';
import 'package:expense_app/models/category.dart';
import 'package:expense_app/models/transaction_item.dart';
import 'package:expense_app/screens/transaction_form_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:expense_app/widgets/money_keypad.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/platforms.dart';
import 'helpers/keypad.dart';

void main() {
  final categories = [
    for (final (i, (name, icon)) in AppDatabase.seedCategories.indexed)
      Category(id: i + 1, name: name, icon: icon.codePoint),
  ];
  final now = DateTime(2025, 10, 12, 9, 30);

  /// Mở form từ một màn gốc, trả về hàm đọc kết quả `pop`.
  Future<TransactionItem? Function()> openForm(
    WidgetTester tester, {
    TransactionItem? existing,
  }) async {
    TransactionItem? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<TransactionItem>(
                    MaterialPageRoute(
                      builder: (_) => TransactionFormScreen(
                        categories: categories,
                        existing: existing,
                        clock: () => now,
                      ),
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return () => result;
  }

  Future<void> save(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(const Key('saveButton')));
    await tester.tap(find.byKey(const Key('saveButton')));
    await tester.pumpAndSettle();
    await waitForScrollbarFade(tester);
  }

  testWidgets('bỏ trống số tiền và loại thì báo lỗi, không đóng form', (
    tester,
  ) async {
    final result = await openForm(tester);
    expect(find.text('Thêm giao dịch'), findsOneWidget);
    await save(tester);
    expect(find.text('Nhập số tiền'), findsOneWidget);
    expect(find.text('Chọn loại dịch vụ'), findsOneWidget);
    expect(find.byType(TransactionFormScreen), findsOneWidget);
    expect(result(), isNull);
  }, variant: bothPlatforms);

  testWidgets('số tiền 0 thì báo lỗi', (tester) async {
    await openForm(tester);
    await typeOnKeypad(tester, '0');
    await tapVisible(tester, find.byKey(const Key('category-1')));
    await save(tester);
    // Bàn phím bỏ số 0 ở đầu nên ô trống → báo lỗi.
    expect(find.text('Nhập số tiền'), findsOneWidget);
    expect(find.byType(TransactionFormScreen), findsOneWidget);
  }, variant: bothPlatforms);

  testWidgets('có số tiền nhưng thiếu loại thì báo lỗi loại', (tester) async {
    await openForm(tester);
    await typeOnKeypad(tester, '50000');
    await save(tester);
    expect(find.text('Nhập số tiền'), findsNothing);
    expect(find.text('Chọn loại dịch vụ'), findsOneWidget);
  }, variant: bothPlatforms);

  testWidgets('tự thêm dấu chấm và trả về giao dịch mới', (tester) async {
    final result = await openForm(tester);
    expect(find.text('12/10/2025'), findsOneWidget);
    expect(find.text('09:30'), findsOneWidget);

    // Thêm mới: bàn phím số mở sẵn.
    expect(find.byType(MoneyKeypad), findsOneWidget);
    await typeOnKeypad(tester, '1000000');
    expect(find.text('1.000.000'), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('category-2')));
    await tester.enterText(find.byKey(const Key('noteField')), '  Grab  ');
    await save(tester);

    expect(find.byType(TransactionFormScreen), findsNothing);
    final tx = result()!;
    expect(tx.id, isNull);
    expect(tx.amount, 1000000);
    expect(tx.categoryId, 2);
    expect(tx.note, 'Grab');
    expect(tx.createdAt, now);
  }, variant: bothPlatforms);

  testWidgets('sửa giữ id và cho xóa ghi chú', (tester) async {
    final existing = TransactionItem(
      id: 7,
      amount: 150000,
      categoryId: 3,
      note: 'Áo',
      createdAt: DateTime(2025, 9, 1, 20, 5),
    );
    final result = await openForm(tester, existing: existing);
    expect(find.text('Sửa giao dịch'), findsOneWidget);
    // Sửa: bàn phím đóng, bấm vào ô số tiền mới mở.
    expect(find.byType(MoneyKeypad), findsNothing);
    expect(find.text('150.000'), findsOneWidget);
    expect(find.text('01/09/2025'), findsOneWidget);
    expect(find.text('20:05'), findsOneWidget);

    await typeOnKeypad(tester, 'C200000');
    await tester.enterText(find.byKey(const Key('noteField')), '');
    await save(tester);

    final tx = result()!;
    expect(tx.id, 7);
    expect(tx.amount, 200000);
    expect(tx.categoryId, 3);
    expect(tx.note, isNull);
    expect(tx.createdAt, DateTime(2025, 9, 1, 20, 5));
  }, variant: bothPlatforms);

  testWidgets('tính toán trên bàn phím: = rồi ✓ đóng bàn phím', (tester) async {
    final result = await openForm(tester);
    await typeOnKeypad(tester, '100000+50000*2');
    expect(find.text('100.000 + 50.000 × 2'), findsOneWidget);
    expect(find.text('= 200.000đ'), findsOneWidget);
    expect(find.text('='), findsOneWidget); // nút ✓ đổi thành =

    await typeOnKeypad(tester, '=');
    expect(find.text('200.000'), findsOneWidget);
    expect(find.byType(MoneyKeypad), findsOneWidget);

    await typeOnKeypad(tester, '='); // lần này là ✓
    expect(find.byType(MoneyKeypad), findsNothing);

    await tapVisible(tester, find.byKey(const Key('category-1')));
    await save(tester);
    expect(result()!.amount, 200000);
  }, variant: bothPlatforms);

  testWidgets('lưu khi còn phép tính treo thì lấy kết quả', (tester) async {
    final result = await openForm(tester);
    await typeOnKeypad(tester, '30000-5000');
    await tapVisible(tester, find.byKey(const Key('category-1')));
    await save(tester);
    expect(result()!.amount, 25000);
  }, variant: bothPlatforms);

  testWidgets('kết quả âm thì báo lỗi', (tester) async {
    await openForm(tester);
    await typeOnKeypad(tester, '1000-5000');
    await tapVisible(tester, find.byKey(const Key('category-1')));
    await save(tester);
    expect(find.text('Số tiền phải lớn hơn 0'), findsOneWidget);
    // Sửa lại thì lỗi biến mất ngay.
    await typeOnKeypad(tester, 'C7');
    expect(find.text('Số tiền phải lớn hơn 0'), findsNothing);
  }, variant: bothPlatforms);

  testWidgets('Android: Back đóng bàn phím trước, bấm ghi chú cũng đóng', (
    tester,
  ) async {
    await openForm(tester);
    expect(find.byType(MoneyKeypad), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(TransactionFormScreen), findsOneWidget);
    expect(find.byType(MoneyKeypad), findsNothing);

    await typeOnKeypad(tester, '5');
    expect(find.byType(MoneyKeypad), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('noteField')));
    expect(find.byType(MoneyKeypad), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(TransactionFormScreen), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('iOS: bàn phím mở vẫn vuốt từ mép trái để quay lại được', (
    tester,
  ) async {
    final result = await openForm(tester);
    expect(find.byType(MoneyKeypad), findsOneWidget);
    await typeOnKeypad(tester, '5000');

    await tester.dragFrom(const Offset(5, 300), const Offset(500, 0));
    await tester.pumpAndSettle();
    expect(find.byType(TransactionFormScreen), findsNothing);
    expect(result(), isNull); // vuốt về là hủy, không lưu
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('iOS: bấm ô ghi chú thì bàn phím số đóng', (tester) async {
    await openForm(tester);
    await tapVisible(tester, find.byKey(const Key('noteField')));
    expect(find.byType(MoneyKeypad), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
