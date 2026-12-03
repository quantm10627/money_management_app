import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Lưu cài đặt nhỏ (ngân hàng đã chọn) vào `settings.json` cạnh file DB.
/// Không cần package ngoài; thư mục được truyền vào để test được.
class SettingsStore {
  static const fileName = 'settings.json';
  static const _keySelectedBanks = 'selected_bank_ids';

  final File _file;
  Map<String, Object?> _data = {};

  SettingsStore(String directoryPath)
    : _file = File(p.join(directoryPath, fileName));

  /// Mở store ở thư mục DB của app (`getDatabasesPath()`) và đọc dữ liệu.
  static Future<SettingsStore> openDefault() async {
    final store = SettingsStore(await getDatabasesPath());
    await store.load();
    return store;
  }

  /// Đọc file. File thiếu hoặc hỏng thì dùng cài đặt trống.
  Future<void> load() async {
    try {
      if (!await _file.exists()) {
        _data = {};
        return;
      }
      final decoded = jsonDecode(await _file.readAsString());
      _data = decoded is Map<String, Object?> ? decoded : {};
    } on FormatException {
      _data = {};
    }
  }

  /// Mã các ngân hàng người dùng đã chọn (xem `BankInfo.id`).
  Set<String> get selectedBankIds {
    final raw = _data[_keySelectedBanks];
    if (raw is! List) return {};
    return raw.whereType<String>().toSet();
  }

  Future<void> setSelectedBankIds(Set<String> ids) async {
    _data[_keySelectedBanks] = ids.toList()..sort();
    await _save();
  }

  Future<void> _save() async {
    await _file.parent.create(recursive: true);
    final tmp = File('${_file.path}.tmp');
    await tmp.writeAsString(jsonEncode(_data), flush: true);
    await tmp.rename(_file.path);
  }
}
