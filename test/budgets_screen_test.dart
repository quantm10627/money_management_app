import 'package:expense_app/data/budget_repository.dart';
import 'package:expense_app/data/transaction_repository.dart';
import 'package:expense_app/models/budget.dart';
import 'package:expense_app/models/transaction_item.dart';
import 'package:expense_app/providers/budgets_provider.dart';
import 'package:expense_app/providers/data_changes.dart';
import 'package:expense_app/screens/budgets_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'helpers/test_db.dart';

void main() {
  late Database db;
  late BudgetRepository budgets;
  late TransactionRepository txs;
  late DataChanges changes;
  late BudgetsProvider provider;

  const food = 1;
  const transport = 2;

  setUp(() async {
    db = await openTestDatabase();
    budgets = BudgetRepository(db);
    txs = TransactionRepository(db);
    changes = DataChanges();
    provider = BudgetsProvider(
      budgets,
      txs,
      changes,
      clock: () => DateTime(2025, 10, 15),
    );
  });
  tearDown(() async {
    provider.dispose();
    await db.close();
  });

  /// Chờ các thao tác DB thật (FFI) chạy xong rồi dựng lại khung hình.
  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump();
  }

  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.runAsync(provider.load);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: Scaffold(body: BudgetsScreen())),
      ),
    );
    await settle(tester);
  }

  testWidgets('ví dụ nghiệm thu: hiện "Còn lại 1.300.000đ"', (tester) async {
    late TransactionItem tx;
    await tester.runAsync(() async {
      await budgets.upsert(
        const Budget(categoryId: food, month: '2025-10', limitAmount: 1800000),
      );
      tx = await txs.insert(
        TransactionItem(
          amount: 500000,
          categoryId: food,
          createdAt: DateTime(2025, 10, 12, 9),
        ),
      );
    });
    await pumpScreen(tester);

    expect(find.text('Tháng 10/2025'), findsOneWidget);
    expect(find.text('Ăn uống'), findsOneWidget);
    expect(find.text('500.000đ / 1.800.000đ'), findsOneWidget);
    expect(find.text('Còn lại 1.300.000đ'), findsOneWidget);

    // Sửa giao dịch ở nơi khác → provider tự tải lại qua DataChanges.
    await tester.runAsync(() async {
      await txs.update(tx.copyWith(amount: 800000));
      changes.transactionsChanged();
    });
    await settle(tester);
    expect(find.text('Còn lại 1.000.000đ'), findsOneWidget);

    await tester.runAsync(() async {
      await txs.delete(tx.id!);
      changes.transactionsChanged();
    });
    await settle(tester);
    expect(find.text('Còn lại 1.800.000đ'), findsOneWidget);
  });

  testWidgets('vượt hạn mức hiện "Vượt ..."', (tester) async {
    await tester.runAsync(() async {
      await budgets.upsert(
        const Budget(categoryId: food, month: '2025-10', limitAmount: 1000000),
      );
      await txs.insert(
        TransactionItem(
          amount: 1200000,
          categoryId: food,
          createdAt: DateTime(2025, 10, 3),
        ),
      );
    });
    await pumpScreen(tester);

    expect(find.text('Vượt 200.000đ'), findsOneWidget);
    final bar = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    final context = tester.element(find.byType(BudgetsScreen));
    expect(bar.color, Theme.of(context).colorScheme.error);
  });

  testWidgets('trống thì hiện hướng dẫn, đổi tháng được', (tester) async {
    await pumpScreen(tester);
    expect(find.text('Chưa đặt hạn mức nào cho tháng này.'), findsOneWidget);

    await tester.tap(find.byTooltip('Tháng sau'));
    await settle(tester);
    expect(find.text('Tháng 11/2025'), findsOneWidget);
  });

  testWidgets('sao chép hạn mức tháng trước', (tester) async {
    await tester.runAsync(() async {
      await budgets.upsert(
        const Budget(categoryId: food, month: '2025-09', limitAmount: 1500000),
      );
      await budgets.upsert(
        const Budget(
          categoryId: transport,
          month: '2025-09',
          limitAmount: 500000,
        ),
      );
    });
    await pumpScreen(tester);
    expect(find.text('Chưa đặt hạn mức nào cho tháng này.'), findsOneWidget);

    await tester.tap(find.text('Sao chép hạn mức tháng trước'));
    await settle(tester);
    await tester.pump();

    expect(find.text('Đã sao chép 2 hạn mức từ tháng trước'), findsOneWidget);
    expect(find.text('Còn lại 1.500.000đ'), findsOneWidget);
    expect(find.text('Còn lại 500.000đ'), findsOneWidget);
    expect(changes.budgetsVersion, 1);
  });

  testWidgets('thêm hạn mức qua form', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.text('Thêm hạn mức'));
    await tester.pumpAndSettle();
    expect(find.text('Thêm hạn mức'), findsWidgets);

    await tester.tap(find.byKey(const Key('budget_category')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ăn uống').last);
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('budget_amount')), '1800000');
    await tester.pump();
    expect(find.text('1.800.000'), findsOneWidget);

    await tester.tap(find.text('Lưu'));
    await settle(tester);
    await tester.pumpAndSettle();

    expect(find.byType(BudgetsScreen), findsOneWidget);
    expect(find.text('Còn lại 1.800.000đ'), findsOneWidget);
    final saved = await tester.runAsync(() => budgets.getForMonth('2025-10'));
    expect(saved!.single.limitAmount, 1800000);
  });
}
