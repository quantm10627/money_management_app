import 'package:expense_app/services/bank_parser.dart';
import 'package:flutter_test/flutter_test.dart';

const vcb = 'com.VCB';
const mb = 'com.mbmobile';

void expectOut(BankParseResult? r, int amount) {
  expect(r, isNotNull);
  expect(r!.amount, amount);
  expect(r.direction, TransactionDirection.outgoing);
}

void main() {
  group('Danh sách ngân hàng', () {
    test('id và package name không trùng nhau', () {
      final ids = kSupportedBanks.map((b) => b.id).toList();
      expect(ids.toSet().length, ids.length);
      final pkgs = kSupportedBanks.expand((b) => b.packageNames).toList();
      expect(pkgs.toSet().length, pkgs.length);
    });

    test('tra cứu theo package và id', () {
      expect(bankForPackage('com.VCB')!.displayName, 'Vietcombank');
      expect(bankForPackage('com.mservice.momotransfer')!.id, 'momo');
      expect(bankForPackage('com.facebook.orca'), isNull);
      expect(bankById('mb')!.packageNames, contains('com.mbmobile'));
      expect(bankById('khong-co'), isNull);
    });
  });

  group('parseAmount', () {
    test('các kiểu ngăn cách', () {
      expect(parseAmount('150,000'), 150000);
      expect(parseAmount('150.000'), 150000);
      expect(parseAmount('150000'), 150000);
      expect(parseAmount('1,500,000'), 1500000);
      expect(parseAmount('1.500.000'), 1500000);
    });
  });

  group('Luật chung – tiền ra', () {
    test('TK ... -150,000VND lúc ... SD: ...', () {
      final r = parseBankNotification(
        vcb,
        'Thông báo biến động số dư',
        'TK 1234xxx567 -150,000VND lúc 12-10-2025 08:30. SD: 2,350,000VND. '
            'ND: thanh toan com trua',
      );
      expectOut(r, 150000);
    });

    test('Số dư TK ... -150.000 VND (dấu chấm)', () {
      final r = parseBankNotification(
        vcb,
        'Biến động số dư',
        'Số dư TK VCB 0123456789 -150.000 VND lúc 12-10-2025 08:30:15. '
            'Số dư 1.234.567 VND. Ref MBVCB.123.abc',
      );
      expectOut(r, 150000);
    });

    test('GD: -150,000 VND kèm số dư phía trước', () {
      final r = parseBankNotification(
        mb,
        'Thông báo biến động số dư',
        'TK 03xxx789|SD: 5,000,000VND|GD: -150,000 VND 12/10/25 08:30|'
            'ND: chuyen tien',
      );
      expectOut(r, 150000);
    });

    test('-150.000đ', () {
      expectOut(
        parseBankNotification(mb, 'Giao dịch', 'Tài khoản -150.000đ'),
        150000,
      );
    });

    test('1,500,000VND không khoảng trắng', () {
      expectOut(
        parseBankNotification(vcb, '', 'TK 0123 -1,500,000VND lúc 08:30'),
        1500000,
      );
    });

    test('số không ngăn cách 150000 VND', () {
      expectOut(
        parseBankNotification(vcb, '', 'GD: -150000 VND. SD: 900000 VND'),
        150000,
      );
    });

    test('có phần thập phân .00', () {
      expectOut(
        parseBankNotification(vcb, '', 'TK 0123 -150,000.00 VND'),
        150000,
      );
    });

    test('dấu trừ unicode −', () {
      expectOut(parseBankNotification(vcb, '', 'GD: −250.000 VND'), 250000);
    });

    test('dạng "vừa giảm 150.000 VND"', () {
      expectOut(
        parseBankNotification(
          vcb,
          'Biến động số dư',
          'Số dư tài khoản 0123 vừa giảm 150.000 VND vào 12/10/2025 08:30. '
              'Số dư hiện tại: 2.000.000 VND',
        ),
        150000,
      );
    });

    test('không nhầm số dư với số tiền giao dịch', () {
      // Số dư đứng trước và lớn hơn nhiều.
      final r = parseBankNotification(
        vcb,
        '',
        'SD: 12,000,000VND. TK 0123 -75,000VND lúc 12-10-2025 21:05',
      );
      expectOut(r, 75000);
    });

    test('không nhầm ngày 12-10-2025 là số tiền', () {
      final r = parseBankNotification(
        vcb,
        '',
        'Giao dịch lúc 12-10-2025 08:30. SD: 1,000,000 VND',
      );
      expect(r, isNull);
    });
  });

  group('Tiền vào', () {
    test('+500,000 trả về chiều incoming', () {
      final r = parseBankNotification(
        vcb,
        'Biến động số dư',
        'TK 1234xxx567 +500,000VND lúc 12-10-2025 09:00. SD: 2,850,000VND',
      );
      expect(r, isNotNull);
      expect(r!.amount, 500000);
      expect(r.direction, TransactionDirection.incoming);
    });

    test('"vừa tăng" là incoming', () {
      final r = parseBankNotification(
        vcb,
        '',
        'Số dư tài khoản vừa tăng 500.000 VND',
      );
      expect(r!.direction, TransactionDirection.incoming);
    });
  });

  group('Bỏ qua', () {
    test('OTP', () {
      expect(
        parseBankNotification(
          vcb,
          'Mã OTP',
          'Mã OTP của bạn là 123456 cho giao dịch -150,000 VND. '
              'Không chia sẻ cho ai.',
        ),
        isNull,
      );
      expect(
        parseBankNotification(mb, '', 'Ma xac thuc giao dich: 654321'),
        isNull,
      );
    });

    test('khuyến mãi / quảng cáo', () {
      expect(
        parseBankNotification(
          mb,
          'Ưu đãi tháng 10',
          'Giảm giá -50.000đ khi thanh toán QR',
        ),
        isNull,
      );
      expect(
        parseBankNotification(
          vcb,
          'Khuyến mãi',
          'Hoàn -20,000 VND cho đơn đầu tiên',
        ),
        isNull,
      );
    });

    test('package không hỗ trợ', () {
      expect(
        parseBankNotification(
          'com.facebook.orca',
          'Tin nhắn',
          'TK 0123 -150,000VND',
        ),
        isNull,
      );
    });

    test('không có số tiền', () {
      expect(
        parseBankNotification(vcb, 'Chào bạn', 'Cập nhật ứng dụng mới'),
        isNull,
      );
    });

    test('số tiền không có đơn vị thì bỏ qua (thận trọng)', () {
      expect(parseBankNotification(vcb, '', 'Mã đơn -12345'), isNull);
    });
  });

  group('Luật riêng theo ngân hàng', () {
    tearDown(() => bankRules.remove('mb'));

    test('được thử trước luật chung', () {
      bankRules['mb'] = [
        (title, body) => body.startsWith('X')
            ? (amount: 1, direction: TransactionDirection.outgoing)
            : null,
      ];
      expect(parseBankNotification(mb, '', 'X -150,000VND')!.amount, 1);
      // Luật riêng không khớp thì rơi về luật chung.
      expect(parseBankNotification(mb, '', 'GD: -150,000VND')!.amount, 150000);
    });
  });

  group('Mẫu thật', () {
    // TODO: Mỗi mẫu thông báo thật người dùng gửi (ghi từ màn debug) là một
    // test ở đây: package name, title, body nguyên văn và kết quả mong đợi
    // (số tiền + chiều, hoặc null nếu phải bỏ qua). Gồm cả tiền ra lẫn tiền
    // vào. Nếu luật chung không đọc đúng, thêm luật vào `bankRules`.
  });
}
