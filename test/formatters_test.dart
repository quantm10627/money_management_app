import 'package:expense_app/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatMoney', () {
    test('ngăn cách hàng nghìn bằng dấu chấm, đuôi đ', () {
      expect(formatMoney(0), '0đ');
      expect(formatMoney(500), '500đ');
      expect(formatMoney(1000), '1.000đ');
      expect(formatMoney(1000000), '1.000.000đ');
      expect(formatMoney(1300000), '1.300.000đ');
      expect(formatMoney(-250000), '-250.000đ');
    });
  });

  group('parseMoney', () {
    test('bỏ ký tự không phải số', () {
      expect(parseMoney('1.000.000'), 1000000);
      expect(parseMoney('150.000đ'), 150000);
      expect(parseMoney(''), isNull);
      expect(parseMoney('abc'), isNull);
    });

    test('formatThousands và parseMoney là nghịch đảo', () {
      for (final v in [1, 999, 1000, 123456789]) {
        expect(parseMoney(formatThousands(v)), v);
      }
    });
  });

  group('thời gian', () {
    test('formatTime dạng HH:mm', () {
      expect(formatTime(DateTime(2025, 10, 12, 9, 5)), '09:05');
      expect(formatTime(DateTime(2025, 10, 12, 23, 59)), '23:59');
    });

    test('formatDayHeader có thứ tiếng Việt', () {
      expect(formatDayHeader(DateTime(2025, 10, 12)), 'Chủ Nhật, 12/10/2025');
      expect(formatDayHeader(DateTime(2025, 10, 13)), 'Thứ Hai, 13/10/2025');
    });
  });

  group('tháng', () {
    test('monthKey dạng YYYY-MM', () {
      expect(monthKey(DateTime(2025, 1, 31)), '2025-01');
      expect(monthKey(DateTime(2025, 12)), '2025-12');
      expect(parseMonthKey('2025-03'), DateTime(2025, 3));
    });

    test('addMonths qua năm', () {
      expect(addMonths(DateTime(2025, 12, 15), 1), DateTime(2026, 1));
      expect(addMonths(DateTime(2025, 1), -1), DateTime(2024, 12));
      expect(startOfNextMonth(DateTime(2025, 12, 31)), DateTime(2026, 1));
    });

    test('formatMonthLabel', () {
      expect(formatMonthLabel(DateTime(2025, 10)), 'Tháng 10/2025');
    });
  });
}
