import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notification_listener_service/notification_listener_service.dart';

import 'app.dart';
import 'data/app_database.dart';
import 'services/debug_notification_log.dart';
import 'services/notification_permissions.dart';
import 'services/settings_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await AppDatabase.instance();
  final settings = await SettingsStore.openDefault();
  final debugLog = DebugNotificationLog();

  // Bản debug: ghi mọi thông báo nhận được (trong bộ nhớ) để lấy mẫu thật.
  if (kDebugMode) {
    NotificationListenerService.notificationsStream.listen((event) {
      if (event.hasRemoved == true) return;
      debugLog.add(
        LoggedNotification(
          receivedAt: DateTime.now(),
          packageName: event.packageName,
          title: event.title,
          body: event.content,
        ),
      );
    });
  }

  runApp(
    ExpenseApp(
      db: db,
      settings: settings,
      permissions: PluginNotificationPermissions(
        FlutterLocalNotificationsPlugin(),
      ),
      debugLog: debugLog,
    ),
  );
}
