/// Đọc số tiền và chiều giao dịch từ nội dung thông báo ngân hàng.
///
/// Thuần Dart, không phụ thuộc Flutter, để test bằng unit test thường.
/// Thứ tự xử lý trong [parseBankNotification]:
/// 1. Chỉ nhận package nằm trong [kSupportedBanks].
/// 2. Bỏ thông báo OTP, khuyến mãi, quảng cáo.
/// 3. Thử các luật riêng của ngân hàng ([bankRules]) — viết theo mẫu thật.
/// 4. Nếu không luật riêng nào khớp, dùng luật chung cho định dạng
///    "biến động số dư" phổ biến ở Việt Nam.
library;

/// Chiều giao dịch.
enum TransactionDirection { outgoing, incoming }

/// Kết quả đọc thông báo: số tiền (VND, số nguyên dương) và chiều giao dịch.
typedef BankParseResult = ({int amount, TransactionDirection direction});

/// Ngân hàng / ví được hỗ trợ.
class BankInfo {
  /// Mã ổn định, dùng để lưu lựa chọn của người dùng.
  final String id;
  final String displayName;
  final List<String> packageNames;

  const BankInfo({
    required this.id,
    required this.displayName,
    required this.packageNames,
  });
}

/// Danh sách ngân hàng hỗ trợ. Package name lấy theo Google Play; những
/// package chưa chắc chắn được ghi chú "CHƯA XÁC MINH" — cần kiểm tra lại bằng
/// màn debug ghi thông báo trên máy thật.
const List<BankInfo> kSupportedBanks = [
  BankInfo(id: 'vcb', displayName: 'Vietcombank', packageNames: ['com.VCB']),
  BankInfo(id: 'mb', displayName: 'MB Bank', packageNames: ['com.mbmobile']),
  BankInfo(
    id: 'tcb',
    displayName: 'Techcombank',
    // CHƯA XÁC MINH: app Techcombank Mobile mới.
    packageNames: ['vn.com.techcombank.bb.app'],
  ),
  BankInfo(id: 'bidv', displayName: 'BIDV', packageNames: ['com.vnpay.bidv']),
  BankInfo(
    id: 'vtb',
    displayName: 'VietinBank',
    packageNames: ['com.vietinbank.ipay'],
  ),
  BankInfo(
    id: 'acb',
    displayName: 'ACB',
    // CHƯA XÁC MINH: ACB ONE.
    packageNames: ['mobile.acb.com.vn'],
  ),
  BankInfo(
    id: 'tpb',
    displayName: 'TPBank',
    packageNames: ['com.tpb.mb.gprsandroid'],
  ),
  BankInfo(
    id: 'vpb',
    displayName: 'VPBank',
    // CHƯA XÁC MINH: VPBank NEO.
    packageNames: ['com.vnpay.vpbankonline'],
  ),
  BankInfo(
    id: 'agribank',
    displayName: 'Agribank',
    packageNames: ['com.vnpay.Agribank3g'],
  ),
  BankInfo(
    id: 'sacombank',
    displayName: 'Sacombank',
    // CHƯA XÁC MINH: Sacombank Pay.
    packageNames: ['com.sacombank.ewallet'],
  ),
  BankInfo(
    id: 'momo',
    displayName: 'MoMo',
    packageNames: ['com.mservice.momotransfer'],
  ),
];

/// Ngân hàng ứng với [id], hoặc null.
BankInfo? bankById(String id) {
  for (final bank in kSupportedBanks) {
    if (bank.id == id) return bank;
  }
  return null;
}

/// Ngân hàng sở hữu [packageName], hoặc null nếu không hỗ trợ.
BankInfo? bankForPackage(String packageName) {
  for (final bank in kSupportedBanks) {
    if (bank.packageNames.contains(packageName)) return bank;
  }
  return null;
}

/// Một luật đọc riêng cho một ngân hàng. Trả về null nếu không khớp, để thử
/// luật tiếp theo.
typedef BankRule = BankParseResult? Function(String title, String body);

/// Luật riêng theo `BankInfo.id`, được thử trước luật chung.
///
/// Thêm luật ở đây khi có mẫu thông báo thật của người dùng, kèm một test
/// trong `test/bank_parser_test.dart` (nhóm "Mẫu thật") cho mỗi mẫu.
final Map<String, List<BankRule>> bankRules = {};

/// Đọc thông báo. Trả về null nếu không phải ngân hàng được hỗ trợ, là OTP,
/// khuyến mãi, hoặc không tìm thấy số tiền giao dịch.
///
/// Tiền vào vẫn được trả về với `direction == incoming`; nơi gọi tự bỏ qua.
BankParseResult? parseBankNotification(
  String packageName,
  String title,
  String body,
) {
  final bank = bankForPackage(packageName);
  if (bank == null) return null;
  final text = '$title\n$body';
  if (isNoiseNotification(text)) return null;

  for (final rule in bankRules[bank.id] ?? const <BankRule>[]) {
    final result = rule(title, body);
    if (result != null) return result;
  }
  return parseGenericBalanceChange(text);
}

final RegExp _noise = RegExp(
  r'\bOTP\b|mã xác (thực|nhận)|ma xac (thuc|nhan)|mật khẩu|mat khau|'
  r'khuyến mãi|khuyen mai|ưu đãi|uu dai|giảm giá|giam gia|quà tặng|qua tang|'
  r'voucher|\bpromo|quảng cáo|quang cao|\bQC\b',
  caseSensitive: false,
  unicode: true,
);

/// Thông báo OTP, khuyến mãi, quảng cáo — luôn bỏ qua.
bool isNoiseNotification(String text) => _noise.hasMatch(text);

/// Số tiền: `150,000` / `150.000` / `1,500,000` / `150000`, có thể kèm phần
/// thập phân `.00` (bị bỏ đi).
const String _amount = r'(\d{1,3}(?:[.,]\d{3})+|\d+)(?:[.,]\d{1,2})?(?!\d)';

/// Đơn vị tiền ngay sau số.
const String _currency = r'\s*(?:VND|VNĐ|đồng|đ|₫)(?![\p{L}\d])';

/// Đoạn số dư (`SD: 1,000,000VND`, `Số dư 1.234.567 VND`, `So du cuoi: ...`)
/// — xóa trước khi tìm số tiền giao dịch để không nhầm số dư với số tiền.
/// Lưu ý "Số dư TK ..." (tiêu đề biến động số dư) không bị xóa vì sau
/// "Số dư" không phải là con số.
final RegExp _balance = RegExp(
  r'(?<![\p{L}\d])(?:SDC|SD|Số dư|So du|Balance|Bal)'
  r'(?:\s*(?:cuối|cuoi|khả dụng|kha dung|hiện tại|hien tai|mới|moi))?'
  r'\s*[:：]?\s*[+\-−–]?\s*'
  '$_amount(?:$_currency)?',
  caseSensitive: false,
  unicode: true,
);

/// Số tiền có dấu `+`/`-` đứng trước và đơn vị tiền đứng sau:
/// `-150,000VND`, `GD: -150.000 VND`, `+500,000 VND`, `-150.000đ`.
/// Dấu phải đứng sau khoảng trắng / dấu câu (không sau chữ số) để không bắt
/// nhầm ngày `12-10-2025`.
final RegExp _signedAmount = RegExp(
  r'(?<![\p{L}\d])([+\-−–])\s?'
  '$_amount$_currency',
  caseSensitive: false,
  unicode: true,
);

/// "vừa giảm 150.000 VND", "tăng 500,000 VND", "trừ 20.000đ".
final RegExp _verbAmount = RegExp(
  r'(?<![\p{L}])(giảm|giam|trừ|tru|tăng|tang|cộng|cong)\s+'
  '$_amount$_currency',
  caseSensitive: false,
  unicode: true,
);

/// Luật chung cho định dạng biến động số dư phổ biến. Thận trọng: chỉ nhận
/// số tiền có dấu `+/-` hoặc đứng sau động từ tăng/giảm, luôn có đơn vị tiền.
BankParseResult? parseGenericBalanceChange(String text) {
  final cleaned = text.replaceAll(_balance, ' ');

  final signed = _signedAmount.firstMatch(cleaned);
  if (signed != null) {
    final amount = parseAmount(signed.group(2)!);
    if (amount != null && amount > 0) {
      final direction = signed.group(1) == '+'
          ? TransactionDirection.incoming
          : TransactionDirection.outgoing;
      return (amount: amount, direction: direction);
    }
  }

  final verb = _verbAmount.firstMatch(cleaned);
  if (verb != null) {
    final amount = parseAmount(verb.group(2)!);
    if (amount != null && amount > 0) {
      final word = verb.group(1)!.toLowerCase();
      const incomingWords = {'tăng', 'tang', 'cộng', 'cong'};
      final direction = incomingWords.contains(word)
          ? TransactionDirection.incoming
          : TransactionDirection.outgoing;
      return (amount: amount, direction: direction);
    }
  }
  return null;
}

/// Đổi chuỗi số tiền (phần đã khớp [_amount], chưa có phần thập phân)
/// thành số nguyên: bỏ dấu `.`/`,` ngăn cách hàng nghìn.
int? parseAmount(String digits) =>
    int.tryParse(digits.replaceAll(RegExp(r'[.,]'), ''));
