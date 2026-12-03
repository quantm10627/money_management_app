import 'package:expense_app/services/raw_hash.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const pkg = 'com.VCB';
  const body = 'TK 0123 -150,000VND lúc 12-10-2025 08:30';

  test('cùng phút cho cùng hash', () {
    final a = computeRawHash(pkg, body, DateTime(2025, 10, 12, 8, 30, 1));
    final b = computeRawHash(pkg, body, DateTime(2025, 10, 12, 8, 30, 59, 999));
    expect(a, b);
  });

  test('khác phút, khác nội dung, khác package thì khác hash', () {
    final base = computeRawHash(pkg, body, DateTime(2025, 10, 12, 8, 30));
    expect(
      computeRawHash(pkg, body, DateTime(2025, 10, 12, 8, 31)),
      isNot(base),
    );
    expect(
      computeRawHash(pkg, '$body.', DateTime(2025, 10, 12, 8, 30)),
      isNot(base),
    );
    expect(
      computeRawHash('com.mbmobile', body, DateTime(2025, 10, 12, 8, 30)),
      isNot(base),
    );
  });

  test('là chuỗi hex 16 ký tự, ổn định giữa các lần chạy', () {
    final h = computeRawHash(pkg, body, DateTime.utc(2025, 10, 12, 1, 30));
    expect(h, matches(RegExp(r'^[0-9a-f]{16}$')));
    expect(computeRawHash(pkg, body, DateTime.utc(2025, 10, 12, 1, 30)), h);
  });

  test('FNV-1a 64-bit đúng giá trị chuẩn', () {
    expect(fnv1a64Hex(''), 'cbf29ce484222325');
    expect(fnv1a64Hex('a'), 'af63dc4c8601ec8c');
    expect(fnv1a64Hex('foobar'), '85944171f73967e8');
  });

  test('có dấu tiếng Việt khác không dấu', () {
    expect(
      computeRawHash(pkg, 'Số dư', DateTime(2025)),
      isNot(computeRawHash(pkg, 'So du', DateTime(2025))),
    );
  });
}
