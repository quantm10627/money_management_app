import 'dart:io';

import 'package:expense_app/app.dart';
import 'package:expense_app/services/debug_notification_log.dart';
import 'package:expense_app/services/settings_store.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'helpers/fake_permissions.dart';
import 'helpers/test_db.dart';

void main() {
  late Database db;
  late Directory dir;

  setUp(() async {
    db = await openTestDatabase();
    dir = await Directory.systemTemp.createTemp('widget_test');
  });
  tearDown(() async {
    await db.close();
    await dir.delete(recursive: true);
  });

  ExpenseApp buildApp() => ExpenseApp(
    db: db,
    settings: SettingsStore(dir.path),
    permissions: FakeNotificationPermissions(),
    debugLog: DebugNotificationLog(),
  );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
  }

  testWidgets('Khung app có 2 tab, nút + chỉ ở tab Giao dịch', (tester) async {
    await tester.pumpWidget(buildApp());
    await settle(tester);

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.widgetWithText(AppBar, 'Giao dịch'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);

    await tester.tap(find.byIcon(Icons.pie_chart_outline));
    await settle(tester);
    // Scaffold thu nhỏ FAB cũ bằng animation; cho thời gian trôi qua hết.
    await tester.pump(const Duration(seconds: 1));
    expect(find.widgetWithText(AppBar, 'Ngân sách'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);
  });

  testWidgets('icon cài đặt mở màn Cài đặt', (tester) async {
    await tester.pumpWidget(buildApp());
    await settle(tester);

    await tester.tap(find.byTooltip('Cài đặt'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Cài đặt'), findsOneWidget);
    expect(find.text('Truy cập thông báo'), findsOneWidget);
  });
}
