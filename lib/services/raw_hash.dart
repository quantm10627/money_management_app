import 'dart:convert';

const int _fnvOffset = 0xcbf29ce484222325;
const int _fnvPrime = 0x100000001b3;

/// Hash chống trùng cho một thông báo ngân hàng: package + nội dung + thời
/// điểm làm tròn xuống đến phút. Cùng một thông báo bị hệ thống gửi lại trong
/// cùng phút sẽ cho cùng hash.
///
/// Dùng FNV-1a 64-bit trên byte UTF-8 (không cần package ngoài), mã hóa hex
/// 16 ký tự. Đủ để chống trùng, không dùng cho mục đích bảo mật.
/// Chỉ chạy trên Dart VM (int 64-bit), không dùng cho web.
String computeRawHash(String packageName, String body, DateTime postedAt) {
  final minute =
      postedAt.millisecondsSinceEpoch ~/ Duration.millisecondsPerMinute;
  return fnv1a64Hex('$packageName\u0000$body\u0000$minute');
}

/// FNV-1a 64-bit của [input] (byte UTF-8), dạng hex 16 ký tự.
String fnv1a64Hex(String input) {
  var hash = _fnvOffset;
  for (final b in utf8.encode(input)) {
    hash ^= b;
    hash *= _fnvPrime; // tràn số tự quấn về 64-bit trên Dart VM
  }
  final high = (hash >> 32) & 0xffffffff;
  final low = hash & 0xffffffff;
  return high.toRadixString(16).padLeft(8, '0') +
      low.toRadixString(16).padLeft(8, '0');
}
