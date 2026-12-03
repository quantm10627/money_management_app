import 'package:intl/intl.dart';

/// Mọi định dạng hiển thị (tiền, giờ, ngày, tháng) nằm ở đây.
/// Các hàm dùng pattern cố định nên không cần khởi tạo dữ liệu locale,
/// trừ [formatDayHeader] tự ghép tên thứ tiếng Việt.

final NumberFormat _thousands = NumberFormat('#,##0', 'en_US');

/// `1000000` → `1.000.000đ`. Số âm → `-1.000.000đ`.
String formatMoney(int amount) {
  final digits = _thousands.format(amount.abs()).replaceAll(',', '.');
  return '${amount < 0 ? '-' : ''}$digitsđ';
}

/// `1000000` → `1.000.000` (không có đơn vị, dùng cho ô nhập).
String formatThousands(int amount) =>
    _thousands.format(amount).replaceAll(',', '.');

/// Đọc số tiền từ chuỗi người dùng nhập (`1.000.000`, `1000000đ`...).
/// Trả về null nếu không có chữ số nào.
int? parseMoney(String input) {
  final digits = input.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return null;
  return int.tryParse(digits);
}

/// `HH:mm`.
String formatTime(DateTime t) => DateFormat('HH:mm').format(t);

/// `dd/MM/yyyy`.
String formatDate(DateTime t) => DateFormat('dd/MM/yyyy').format(t);

/// `dd/MM/yyyy HH:mm`.
String formatDateTime(DateTime t) => DateFormat('dd/MM/yyyy HH:mm').format(t);

const _weekdays = [
  'Thứ Hai',
  'Thứ Ba',
  'Thứ Tư',
  'Thứ Năm',
  'Thứ Sáu',
  'Thứ Bảy',
  'Chủ Nhật',
];

/// `Thứ Hai, 12/10/2025`.
String formatDayHeader(DateTime day) =>
    '${_weekdays[day.weekday - 1]}, ${formatDate(day)}';

/// Khóa tháng `YYYY-MM` dùng trong DB.
String monthKey(DateTime month) =>
    '${month.year.toString().padLeft(4, '0')}-${month.month.toString().padLeft(2, '0')}';

/// Ngày đầu tháng từ khóa `YYYY-MM`.
DateTime parseMonthKey(String key) {
  final parts = key.split('-');
  return DateTime(int.parse(parts[0]), int.parse(parts[1]));
}

/// `Tháng 10/2025`.
String formatMonthLabel(DateTime month) => 'Tháng ${month.month}/${month.year}';

/// Ngày đầu tháng chứa [t].
DateTime startOfMonth(DateTime t) => DateTime(t.year, t.month);

/// Ngày đầu tháng kế tiếp (mốc trên, không bao gồm). Dart tự xử lý tháng 13.
DateTime startOfNextMonth(DateTime t) => DateTime(t.year, t.month + 1);

/// Cộng [delta] tháng vào tháng chứa [t] (trả về ngày đầu tháng).
DateTime addMonths(DateTime t, int delta) => DateTime(t.year, t.month + delta);
