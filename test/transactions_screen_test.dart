import 'package:expense_app/data/transaction_repository.dart';
import 'package:expense_app/models/transaction_item.dart';
import 'package:expense_app/providers/data_changes.dart';
import 'package:expense_app/providers/transactions_provider.dart';
import 'package:expense_app/screens/transaction_form_screen.dart';
import 'package:expense_app/screens/transactions_screen.dart';
import 'package:expense_app/utils/formatters.dart';
import 'package:expense_app/widgets/day_section.dart';
import 'package:expense_app/widgets/transaction_tile.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'helpers/platforms.dart';
import 'helpers/keypad.dart';
import 'helpers/test_db.dart';

void main() {
  final now = DateTime(2025, 10, 20, 10, 0);
  final day12 = DateTime(2025, 10, 12);

  late Database db;
  late TransactionRepository repo;
  late DataChanges changes;
  late TransactionsProvider provider;

  /// DB FFI chạy I/O thật: cho thời gian thật trôi trong `runAsync` rồi
  /// `pump` để chạy tiếp các future đã hoàn tất trong vùng fake-async.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
  }

  Future<void> setUpApp(
    WidgetTester tester, {
    List<TransactionItem> seed = const [],
  }) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.runAsync(() async {
      db = await openTestDatabase();
      repo = TransactionRepository(db);
      for (final t in seed) {
        await repo.insert(t);
      }
    });
    changes = DataChanges();
    provider = TransactionsProvider(repo, changes, clock: () => now);
    await tester.runAsync(provider.load);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          home: Scaffold(
            body: const TransactionsScreen(),
            floatingActionButton: Builder(
              builder: (context) => FloatingActionButton(
                onPressed: () => TransactionsScreen.openAddForm(context),
                child: const Icon(Icons.add),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> tearDownApp(WidgetTester tester) async {
    // Hết thời gian hiển thị SnackBar, rồi gỡ cây widget.
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpWidget(const SizedBox());
    provider.dispose();
    await tester.runAsync(db.close);
  }

  final seed12 = [
    TransactionItem(
      amount: 3000000,
      categoryId: 3,
      createdAt: DateTime(2025, 10, 12, 18, 0),
    ),
    TransactionItem(
      amount: 1000000,
      categoryId: 1,
      note: 'Ăn trưa',
      createdAt: DateTime(2025, 10, 12, 12, 15),
    ),
  ];

  Finder tilesInDay(DateTime day) => find.descendant(
    of: find.byKey(ValueKey(day)),
    matching: find.byType(TransactionTile),
  );

  testWidgets('2 giao dịch ngày 12/10/2025: khung ngày đó có đúng 2 dòng, '
      'các ngày khác chỉ có tiêu đề', (tester) async {
    await setUpApp(tester, seed: seed12);

    expect(find.text('Tháng 10/2025'), findsOneWidget);
    expect(find.text('Tổng chi: 4.000.000đ'), findsOneWidget);
    // Tháng hiện tại: từ 20/10 về 1/10.
    expect(find.byType(DaySection), findsNWidgets(20));
    expect(find.text(formatDayHeader(now)), findsOneWidget);
    expect(find.text(formatDayHeader(DateTime(2025, 10, 21))), findsNothing);

    expect(find.text('Chủ Nhật, 12/10/2025'), findsOneWidget);
    expect(tilesInDay(day12), findsNWidgets(2));
    expect(find.byType(TransactionTile), findsNWidgets(2));

    // Sắp theo giờ: 12:15 trước 18:00.
    final tiles = tester
        .widgetList<TransactionTile>(tilesInDay(day12))
        .toList();
    expect(tiles.map((t) => t.transaction.amount), [1000000, 3000000]);
    expect(find.text('1.000.000đ'), findsOneWidget);
    expect(find.text('3.000.000đ'), findsOneWidget);
    expect(find.text('12:15'), findsOneWidget);
    expect(find.text('18:00'), findsOneWidget);
    expect(find.text('Ăn uống'), findsOneWidget);
    expect(find.text('Mua sắm'), findsOneWidget);
    expect(find.text('Ăn trưa'), findsOneWidget);
    // Tổng của ngày ở tiêu đề.
    expect(find.text('4.000.000đ'), findsOneWidget);

    await tearDownApp(tester);
  }, variant: bothPlatforms);

  testWidgets('bấm vào dòng để sửa số tiền', (tester) async {
    await setUpApp(tester, seed: seed12);

    await tester.tap(find.text('1.000.000đ'));
    await tester.pumpAndSettle();
    expect(find.byType(TransactionFormScreen), findsOneWidget);
    expect(find.text('Sửa giao dịch'), findsOneWidget);

    await typeOnKeypad(tester, 'C2000000');
    await tapVisible(tester, find.byKey(const Key('saveButton')));
    await tester.pumpAndSettle();
    await settle(tester);

    expect(find.byType(TransactionFormScreen), findsNothing);
    expect(find.text('1.000.000đ'), findsNothing);
    expect(find.text('2.000.000đ'), findsOneWidget);
    expect(find.text('Tổng chi: 5.000.000đ'), findsOneWidget);
    expect(tilesInDay(day12), findsNWidgets(2));
    expect(changes.transactionsVersion, 1);

    final stored = await tester.runAsync(() => repo.getByMonth(now));
    expect(stored!.map((t) => t.amount), containsAll([2000000, 3000000]));

    await tearDownApp(tester);
  }, variant: bothPlatforms);

  testWidgets('vuốt để xóa, có xác nhận', (tester) async {
    await setUpApp(tester, seed: seed12);

    // Hủy thì giữ nguyên.
    await tester.drag(find.text('1.000.000đ'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(find.text('Xóa giao dịch?'), findsOneWidget);
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(find.byType(TransactionTile), findsNWidgets(2));

    // Xác nhận thì xóa.
    await tester.drag(find.text('1.000.000đ'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Xóa'));
    await tester.pumpAndSettle();
    await settle(tester);

    expect(find.text('Đã xóa giao dịch'), findsOneWidget);
    expect(find.text('1.000.000đ'), findsNothing);
    expect(tilesInDay(day12), findsNWidgets(1));
    expect(find.text('Tổng chi: 3.000.000đ'), findsOneWidget);
    final stored = await tester.runAsync(() => repo.getByMonth(now));
    expect(stored!.single.amount, 3000000);

    await tearDownApp(tester);
  }, variant: bothPlatforms);

  testWidgets('nút + thêm giao dịch vào hôm nay', (tester) async {
    await setUpApp(tester);
    expect(find.byType(TransactionTile), findsNothing);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('Thêm giao dịch'), findsOneWidget);

    await typeOnKeypad(tester, '45000');
    await tapVisible(tester, find.byKey(const Key('category-2')));
    await tapVisible(tester, find.byKey(const Key('saveButton')));
    await tester.pumpAndSettle();
    await settle(tester);

    expect(tilesInDay(DateTime(2025, 10, 20)), findsOneWidget);
    expect(find.text('45.000đ'), findsWidgets);
    expect(find.text('10:00'), findsOneWidget);
    expect(find.text('Di chuyển'), findsOneWidget);

    await tearDownApp(tester);
  }, variant: bothPlatforms);

  testWidgets('chọn tháng: không qua tháng sau, lùi về tháng 9', (
    tester,
  ) async {
    await setUpApp(tester, seed: seed12);

    final next = find.byKey(const Key('nextMonth'));
    expect(tester.widget<IconButton>(next).onPressed, isNull);

    await tester.tap(find.byKey(const Key('previousMonth')));
    await settle(tester);
    expect(find.text('Tháng 9/2025'), findsOneWidget);
    expect(find.byType(DaySection), findsNWidgets(30));
    expect(find.byType(TransactionTile), findsNothing);
    expect(find.text('Thứ Ba, 30/09/2025'), findsOneWidget);
    expect(tester.widget<IconButton>(next).onPressed, isNotNull);

    await tester.tap(next);
    await settle(tester);
    expect(find.text('Tháng 10/2025'), findsOneWidget);
    expect(find.byType(TransactionTile), findsNWidgets(2));

    await tearDownApp(tester);
  }, variant: bothPlatforms);
}
