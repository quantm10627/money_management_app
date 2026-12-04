import 'package:flutter/foundation.dart';

/// Một thông báo đã ghi lại (chỉ dùng ở màn debug).
class LoggedNotification {
  final DateTime receivedAt;
  final String packageName;
  final String title;
  final String body;

  const LoggedNotification({
    required this.receivedAt,
    required this.packageName,
    required this.title,
    required this.body,
  });

  /// Dạng văn bản để người dùng copy gửi cho người viết regex.
  String toCopyText() =>
      'package: $packageName\ntitle: $title\nbody: $body\n'
      'time: ${receivedAt.toIso8601String()}';
}

/// Nhật ký thông báo cho màn debug. Chỉ giữ trong bộ nhớ (mất khi tắt app),
/// không ghi xuống đĩa, không gửi đi đâu. Chỉ được bật ở bản debug.
class DebugNotificationLog extends ChangeNotifier {
  static const maxEntries = 50;

  final List<LoggedNotification> _entries = [];

  /// Mới nhất ở đầu.
  List<LoggedNotification> get entries => List.unmodifiable(_entries);

  void add(LoggedNotification entry) {
    _entries.insert(0, entry);
    if (_entries.length > maxEntries) _entries.removeLast();
    notifyListeners();
  }

  void clear() {
    _entries.clear();
    notifyListeners();
  }

  /// Toàn bộ nhật ký dạng văn bản, cách nhau bởi dòng trống.
  String toCopyText() => _entries.map((e) => e.toCopyText()).join('\n\n');
}
