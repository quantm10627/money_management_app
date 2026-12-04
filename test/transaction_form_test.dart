import 'package:expense_app/data/app_database.dart';
import 'package:expense_app/models/category.dart';
import 'package:expense_app/models/transaction_item.dart';
import 'package:expense_app/screens/transaction_form_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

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
    TransactionItem? prefill,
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
                        prefill: prefill,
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
  });

  testWidgets('số tiền 0 thì báo lỗi', (tester) async {
    await openForm(tester);
    await tester.enterText(find.byKey(const Key('amountField')), '0');
    await tester.tap(find.byKey(const Key('category-1')));
    await save(tester);
    // Formatter xóa số 0 ở đầu nên ô trống → báo lỗi.
    expect(find.text('Nhập số tiền'), findsOneWidget);
    expect(find.byType(TransactionFormScreen), findsOneWidget);
  });

  testWidgets('có số tiền nhưng thiếu loại thì báo lỗi loại', (tester) async {
    await openForm(tester);
    await tester.enterText(find.byKey(const Key('amountField')), '50000');
    await save(tester);
    expect(find.text('Nhập số tiền'), findsNothing);
    expect(find.text('Chọn loại dịch vụ'), findsOneWidget);
  });

  testWidgets('tự thêm dấu chấm và trả về giao dịch mới', (tester) async {
    final result = await openForm(tester);
    expect(find.text('12/10/2025'), findsOneWidget);
    expect(find.text('09:30'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('amountField')), '1000000');
    await tester.pump();
    expect(find.text('1.000.000'), findsOneWidget);
    await tester.tap(find.byKey(const Key('category-2')));
    await tester.enterText(find.byKey(const Key('noteField')), '  Grab  ');
    await save(tester);

    expect(find.byType(TransactionFormScreen), findsNothing);
    final tx = result()!;
    expect(tx.id, isNull);
    expect(tx.amount, 1000000);
    expect(tx.categoryId, 2);
    expect(tx.note, 'Grab');
    expect(tx.createdAt, now);
    expect(tx.source, TransactionSource.manual);
  });

  testWidgets('sửa giữ id, nguồn và cho xóa ghi chú', (tester) async {
    final existing = TransactionItem(
      id: 7,
      amount: 150000,
      categoryId: 3,
      note: 'Áo',
      createdAt: DateTime(2025, 9, 1, 20, 5),
      source: TransactionSource.bankNotification,
    );
    final result = await openForm(tester, existing: existing);
    expect(find.text('Sửa giao dịch'), findsOneWidget);
    expect(find.text('150.000'), findsOneWidget);
    expect(find.text('01/09/2025'), findsOneWidget);
    expect(find.text('20:05'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('amountField')), '200000');
    await tester.enterText(find.byKey(const Key('noteField')), '');
    await save(tester);

    final tx = result()!;
    expect(tx.id, 7);
    expect(tx.amount, 200000);
    expect(tx.categoryId, 3);
    expect(tx.note, isNull);
    expect(tx.createdAt, DateTime(2025, 9, 1, 20, 5));
    expect(tx.source, TransactionSource.bankNotification);
  });

  testWidgets('prefill điền sẵn số tiền, thời gian và nguồn', (tester) async {
    final prefill = TransactionItem(
      amount: 150000,
      categoryId: 0, // chưa phân loại
      createdAt: DateTime(2025, 10, 11, 7, 45),
      source: TransactionSource.bankNotification,
    );
    final result = await openForm(tester, prefill: prefill);
    expect(find.text('Thêm giao dịch'), findsOneWidget);
    expect(find.text('150.000'), findsOneWidget);
    expect(find.text('07:45'), findsOneWidget);

    await save(tester);
    expect(find.text('Chọn loại dịch vụ'), findsOneWidget);

    await tester.tap(find.byKey(const Key('category-1')));
    await save(tester);
    final tx = result()!;
    expect(tx.id, isNull);
    expect(tx.amount, 150000);
    expect(tx.categoryId, 1);
    expect(tx.createdAt, DateTime(2025, 10, 11, 7, 45));
    expect(tx.source, TransactionSource.bankNotification);
  });
}
