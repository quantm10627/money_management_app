import 'package:expense_app/services/debug_notification_log.dart';
import 'package:flutter_test/flutter_test.dart';

LoggedNotification entry(int i) => LoggedNotification(
  receivedAt: DateTime(2025, 10, 12, 9, i),
  packageName: 'com.VCB',
  title: 'Tiêu đề $i',
  body: 'Nội dung $i',
);

void main() {
  test('mới nhất ở đầu và báo thay đổi', () {
    final log = DebugNotificationLog();
    var notified = 0;
    log.addListener(() => notified++);

    log.add(entry(1));
    log.add(entry(2));

    expect(log.entries.map((e) => e.title), ['Tiêu đề 2', 'Tiêu đề 1']);
    expect(notified, 2);
  });

  test('chỉ giữ tối đa maxEntries mục, bỏ mục cũ nhất', () {
    final log = DebugNotificationLog();
    for (var i = 0; i < DebugNotificationLog.maxEntries + 5; i++) {
      log.add(entry(i));
    }
    expect(log.entries, hasLength(DebugNotificationLog.maxEntries));
    expect(log.entries.last.title, 'Tiêu đề 5');
  });

  test('clear xóa hết', () {
    final log = DebugNotificationLog()..add(entry(1));
    log.clear();
    expect(log.entries, isEmpty);
  });

  test('toCopyText gồm package, title, body', () {
    final log = DebugNotificationLog()
      ..add(entry(1))
      ..add(entry(2));
    final text = log.toCopyText();
    expect(text, contains('package: com.VCB'));
    expect(text, contains('title: Tiêu đề 2\nbody: Nội dung 2'));
    expect(text.indexOf('Tiêu đề 2'), lessThan(text.indexOf('Tiêu đề 1')));
  });
}
