import 'package:expense_app/services/notification_permissions.dart';

/// Quyền giả cho widget test: ghi lại các lần gọi, trạng thái chỉnh tay.
class FakeNotificationPermissions implements NotificationPermissions {
  bool listenerGranted;
  bool appNotificationsEnabled;
  bool grantOnRequest;
  int openListenerSettingsCalls = 0;
  int requestAppNotificationsCalls = 0;

  FakeNotificationPermissions({
    this.listenerGranted = false,
    this.appNotificationsEnabled = false,
    this.grantOnRequest = true,
  });

  @override
  Future<bool> isListenerGranted() async => listenerGranted;

  @override
  Future<void> openListenerSettings() async => openListenerSettingsCalls++;

  @override
  Future<bool> areAppNotificationsEnabled() async => appNotificationsEnabled;

  @override
  Future<bool> requestAppNotifications() async {
    requestAppNotificationsCalls++;
    if (grantOnRequest) appNotificationsEnabled = true;
    return appNotificationsEnabled;
  }
}
