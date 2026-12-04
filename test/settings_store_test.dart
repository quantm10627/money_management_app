import 'dart:io';

import 'package:expense_app/services/settings_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('settings_store_test');
  });

  tearDown(() => dir.delete(recursive: true));

  test('chưa có file thì danh sách trống', () async {
    final store = SettingsStore(dir.path);
    await store.load();
    expect(store.selectedBankIds, isEmpty);
  });

  test('lưu rồi đọc lại ở store mới', () async {
    final store = SettingsStore(dir.path);
    await store.load();
    await store.setSelectedBankIds({'vcb', 'mb'});
    await store.setSelectedBankIds({'vcb', 'mb', 'momo'});

    final again = SettingsStore(dir.path);
    await again.load();
    expect(again.selectedBankIds, {'vcb', 'mb', 'momo'});
  });

  test('file hỏng thì dùng cài đặt trống', () async {
    await File(p.join(dir.path, SettingsStore.fileName)).writeAsString('{oops');
    final store = SettingsStore(dir.path);
    await store.load();
    expect(store.selectedBankIds, isEmpty);
  });
}
