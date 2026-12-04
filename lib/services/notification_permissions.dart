import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:notification_listener_service/notification_listener_service.dart';

/// Hai quyền mà tính năng 3 cần. Tách thành interface để test màn Cài đặt
/// bằng bản giả, không gọi platform channel.
abstract class NotificationPermissions {
  /// Quyền "Truy cập thông báo" (đọc thông báo của app ngân hàng).
  Future<bool> isListenerGranted();

  /// Mở trang cài đặt hệ thống để người dùng bật quyền đọc thông báo.
  Future<void> openListenerSettings();

  /// App có được phép hiện thông báo của chính nó không.
  Future<bool> areAppNotificationsEnabled();

  /// Xin `POST_NOTIFICATIONS` (Android 13+). Trả về đã được cấp hay chưa.
  Future<bool> requestAppNotifications();
}

/// Bản thật, dùng `notification_listener_service` và
/// `flutter_local_notifications`.
class PluginNotificationPermissions implements NotificationPermissions {
  final FlutterLocalNotificationsPlugin _local;

  PluginNotificationPermissions(this._local);

  AndroidFlutterLocalNotificationsPlugin? get _android => _local
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<bool> isListenerGranted() =>
      NotificationListenerService.isPermissionGranted();

  @override
  Future<void> openListenerSettings() async {
    await NotificationListenerService.requestPermission();
  }

  @override
  Future<bool> areAppNotificationsEnabled() async =>
      await _android?.areNotificationsEnabled() ?? false;

  @override
  Future<bool> requestAppNotifications() async =>
      await _android?.requestNotificationsPermission() ?? false;
}
