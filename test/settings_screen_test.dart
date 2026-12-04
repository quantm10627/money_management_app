import 'dart:io';

import 'package:expense_app/screens/settings_screen.dart';
import 'package:expense_app/services/debug_notification_log.dart';
import 'package:expense_app/services/notification_permissions.dart';
import 'package:expense_app/services/settings_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'helpers/fake_permissions.dart';

void main() {
  late Directory dir;
  late SettingsStore store;
  late FakeNotificationPermissions perms;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('settings_screen_test');
    store = SettingsStore(dir.path);
    perms = FakeNotificationPermissions();
  });

  tearDown(() => dir.delete(recursive: true));

  Future<void> pumpScreen(WidgetTester tester, {bool debug = false}) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider.value(value: store),
          Provider<NotificationPermissions>.value(value: perms),
          ChangeNotifierProvider(create: (_) => DebugNotificationLog()),
        ],
        child: MaterialApp(home: SettingsScreen(showDebugLog: debug)),
      ),
    );
    await tester.pump();
  }

  testWidgets('hiện trạng thái quyền chưa bật và nút mở cài đặt', (
    tester,
  ) async {
    await pumpScreen(tester);

    expect(find.textContaining('Chưa bật'), findsNWidgets(2));
    await tester.tap(find.text('Mở cài đặt'));
    expect(perms.openListenerSettingsCalls, 1);
  });

  testWidgets('xin quyền hiện thông báo rồi cập nhật trạng thái', (
    tester,
  ) async {
    perms.listenerGranted = true;
    await pumpScreen(tester);
    expect(find.textContaining('Đã bật'), findsOneWidget);

    await tester.tap(find.text('Cho phép'));
    await tester.pump();
    expect(perms.requestAppNotificationsCalls, 1);
    expect(find.textContaining('Đã bật'), findsNWidgets(2));
    expect(find.text('Cho phép'), findsNothing);
  });

  testWidgets('chọn ngân hàng được lưu vào SettingsStore', (tester) async {
    await pumpScreen(tester);

    // Ghi file là IO thật: chạy trong runAsync để nó kịp hoàn tất.
    await tester.runAsync(() async {
      await tester.tap(find.widgetWithText(CheckboxListTile, 'Vietcombank'));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pump();

    expect(store.selectedBankIds, {'vcb'});
    final reloaded = SettingsStore(dir.path);
    await tester.runAsync(reloaded.load);
    expect(reloaded.selectedBankIds, {'vcb'});
  });

  /// Cuộn tới mục "Pin" (gần cuối danh sách, ListView dựng phần tử lười).
  Future<void> scrollToBatterySection(WidgetTester tester) async {
    await tester.scrollUntilVisible(find.text('Pin'), 300);
    await tester.pumpAndSettle();
  }

  testWidgets('bản thường không có mục nhật ký debug', (tester) async {
    await pumpScreen(tester);
    await scrollToBatterySection(tester);
    await tester.drag(find.byType(ListView), const Offset(0, -1000));
    await tester.pumpAndSettle();
    expect(find.text('Nhật ký thông báo'), findsNothing);
  });

  testWidgets('bản debug mở được màn nhật ký thông báo', (tester) async {
    await pumpScreen(tester, debug: true);
    await scrollToBatterySection(tester);
    await tester.scrollUntilVisible(find.text('Nhật ký thông báo'), 300);
    await tester.ensureVisible(find.text('Nhật ký thông báo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nhật ký thông báo'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Chưa có thông báo nào'), findsOneWidget);
  });
}
