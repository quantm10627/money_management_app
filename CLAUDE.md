# CLAUDE.md – App quản lý chi tiêu cá nhân

## Nhiệm vụ

Claude **tự thực hiện toàn bộ quy trình** xây dựng app, từ tạo project đến file APK release: viết code, viết test, chạy kiểm tra, sửa lỗi, commit. Người dùng chỉ làm những việc mà AI không làm thay được (xem mục "Khi nào dừng lại hỏi").

- App Android ghi chi tiêu cá nhân, đơn giản hơn Money Lover, chỉ có 3 tính năng.
- Kế hoạch gốc (lộ trình, sơ đồ): https://claude.ai/artifact/9y24CUGd2q4c4VbgsvzVHM
- Luôn trả lời và viết commit message bằng **tiếng Việt**. Code, tên biến, tên file dùng tiếng Anh.

## Cách làm việc

1. Đầu mỗi phiên: đọc file này, xem mục **Tiến độ** để biết đang ở đâu, chạy `git log --oneline -10`.
2. Làm lần lượt từng giai đoạn trong mục **Lộ trình triển khai**, không nhảy cóc.
3. Với mỗi đầu việc: viết code, viết test, chạy `flutter analyze` và `flutter test`, rồi commit.
4. Hết một giai đoạn: kiểm tra đủ **tiêu chí hoàn thành** của giai đoạn đó, chạy `flutter build apk --debug`, cập nhật mục **Tiến độ** trong file này, rồi báo cáo ngắn cho người dùng: đã xong gì, cần họ thử gì trên điện thoại.
5. Quyết định kỹ thuật thông thường: **tự quyết, không hỏi**. Chọn cách đơn giản và chuẩn nhất, ghi một dòng vào mục **Nhật ký quyết định**.
6. Gặp lỗi thì tự đọc log, tự sửa. Chỉ hỏi người dùng khi đã thử 3 cách mà vẫn không được, kèm mô tả đã thử gì.

### Khi nào dừng lại hỏi người dùng

- Cần thao tác trên **điện thoại thật**: cắm máy, bật USB debugging, cấp quyền "Truy cập thông báo", thử chuyển khoản.
- Cần **dữ liệu thật**: tên ngân hàng người dùng dùng và mẫu nội dung thông báo (giai đoạn 3).
- Cài phần mềm hệ thống cần quyền admin, hoặc cần tạo tài khoản.
- Muốn thêm package ngoài danh sách ở mục Công nghệ, hoặc làm gì ngoài phạm vi.

### Không được làm

- Không `git push --force`, không xóa lịch sử Git, không xóa file ngoài thư mục project.
- Không tắt hay bỏ qua test để cho "xanh". Test fail thì sửa code hoặc sửa test cho đúng đặc tả.
- Không gửi dữ liệu người dùng ra ngoài thiết bị (không analytics, không gọi API mạng).
- Không commit `build/`, `.dart_tool/`, file keystore hay mật khẩu.

## Công nghệ

| Thành phần | Lựa chọn |
| --- | --- |
| Framework | Flutter (Dart), chỉ build Android, `minSdk` 26 |
| Cơ sở dữ liệu | SQLite qua `sqflite`, viết SQL thủ công, không dùng ORM |
| Test database | `sqflite_common_ffi` (dev dependency) để chạy SQLite trong unit test |
| Quản lý state | `provider` |
| Định dạng ngày, tiền | `intl` (locale `vi_VN`) |
| Đọc thông báo ngân hàng | `notification_listener_service` (kiểm tra phiên bản mới nhất khi cài) |
| Gửi thông báo của app | `flutter_local_notifications` |

Dữ liệu chỉ lưu trên máy: không có server, không đăng nhập, không đồng bộ cloud.

## Cấu trúc thư mục

```
lib/
  main.dart
  app.dart                  # MaterialApp, theme, điều hướng
  models/                   # Category, TransactionItem, Budget, PendingBankEvent
  data/
    app_database.dart       # mở DB, onCreate, seed categories
    transaction_repository.dart
    budget_repository.dart
    pending_repository.dart
  providers/                # ChangeNotifier cho từng màn hình
  screens/
    transactions_screen.dart   # tính năng 1
    transaction_form_screen.dart
    budgets_screen.dart        # tính năng 2
    budget_form_screen.dart
    pending_screen.dart        # giao dịch ngân hàng chờ phân loại
    settings_screen.dart       # bật quyền đọc thông báo, chọn ngân hàng
  widgets/                  # DaySection, TransactionTile, BudgetProgress
  services/
    bank_notification_service.dart
    bank_parser.dart        # regex, thuần Dart, không phụ thuộc Flutter
    local_notification_service.dart
  utils/formatters.dart     # tiền, giờ, tháng
test/
```

## Thiết kế dữ liệu (DB version 1, tạo đủ 4 bảng ngay từ đầu)

| Bảng | Cột | Ghi chú |
| --- | --- | --- |
| `categories` | `id`, `name`, `icon` | Seed: Ăn uống, Di chuyển, Mua sắm, Hóa đơn, Giải trí, Khác. `icon` là `codePoint` của Material Icon |
| `transactions` | `id`, `amount`, `category_id`, `note`, `created_at`, `source` | `source`: `manual` hoặc `bank_notification` |
| `budgets` | `id`, `category_id`, `month`, `limit_amount` | `UNIQUE(category_id, month)` |
| `pending_bank_events` | `id`, `amount`, `occurred_at`, `bank`, `raw_hash`, `status` | `raw_hash` UNIQUE để chống trùng. `status`: `pending`, `done`, `dismissed` |

### Quy ước bắt buộc

- Tiền (`amount`, `limit_amount`) là **số nguyên VND**, không dùng `double`.
- Thời gian (`created_at`, `occurred_at`) là **mili giây** từ epoch, theo giờ máy.
- `month` là chuỗi `YYYY-MM`.
- Hiển thị tiền dạng `1.000.000đ`, giờ dạng `HH:mm`. Mọi định dạng nằm trong `utils/formatters.dart`.
- **Không lưu biến "đã chi".** Số đã chi luôn tính bằng SQL:

```sql
SELECT COALESCE(SUM(amount), 0) FROM transactions
WHERE category_id = ? AND created_at >= ? AND created_at < ?;
```

Còn lại = `limit_amount` − đã chi.

## Đặc tả tính năng

### Điều hướng
Thanh điều hướng dưới có 2 tab: **Giao dịch** và **Ngân sách**. Nút `+` ở tab Giao dịch mở form thêm giao dịch. Icon cài đặt trên AppBar. Nếu có giao dịch ngân hàng đang chờ, hiện banner "Có N giao dịch chờ phân loại".

### 1. Danh sách giao dịch theo ngày
- Có nút chọn tháng (trước/sau), mặc định là tháng hiện tại.
- Mỗi ngày trong tháng là một khung, ngày mới nhất ở trên. Với tháng hiện tại thì chỉ hiện đến hôm nay.
- Ngày có giao dịch: mỗi giao dịch một dòng `icon – tên dịch vụ – số tiền – HH:mm`, sắp theo giờ.
- Ngày không có giao dịch: chỉ hiện tiêu đề ngày (ví dụ `Thứ Hai, 12/10/2025`).
- Bấm vào dòng để sửa, vuốt sang để xóa (có xác nhận).
- Form gồm: số tiền (bắt buộc, > 0, bàn phím số, tự thêm dấu chấm ngăn cách), loại dịch vụ (bắt buộc), ngày giờ (mặc định là bây giờ), ghi chú (tùy chọn).

### 2. Ngân sách theo loại dịch vụ
- Tab Ngân sách liệt kê các loại đã đặt hạn mức trong tháng đang chọn: tên, đã chi / hạn mức, còn lại, thanh tiến độ.
- Màu: dưới 80% là bình thường, từ 80% đến 100% là cảnh báo, trên 100% là vượt (hiện "Vượt X đ").
- Thêm hoặc sửa hạn mức cho một loại trong một tháng. Có nút "Sao chép hạn mức tháng trước".

### 3. Bắt thông báo ngân hàng (chỉ Android)
Luồng: ngân hàng gửi thông báo → `bank_notification_service` nhận → lọc theo package name của ngân hàng đã chọn → `bank_parser` đọc số tiền và chiều giao dịch → nếu là tiền ra thì lưu vào `pending_bank_events` (bỏ qua nếu `raw_hash` đã có) → gửi thông báo của app "Bạn vừa chi 150.000đ – bấm để phân loại" → người dùng bấm vào → mở form đã điền sẵn số tiền và thời gian → lưu giao dịch với `source = bank_notification` và đánh dấu event là `done`.

Ràng buộc:
- Màn Cài đặt có nút mở trang cấp quyền "Truy cập thông báo" và hiện trạng thái quyền. Xin quyền `POST_NOTIFICATIONS` trên Android 13 trở lên.
- **App không tự mở màn hình từ nền** (Android 10+ chặn). Luôn đi qua thông báo của app. Xử lý cả trường hợp app đang tắt hẳn: đọc payload khi mở app (launch details).
- Nếu người dùng không bấm thông báo, event vẫn nằm trong màn "Chờ phân loại" để xử lý sau, hoặc có thể bỏ qua.
- `bank_parser` là hàm thuần: đầu vào (package name, title, body), đầu ra (amount, direction) hoặc null. Bỏ qua tiền vào, OTP, khuyến mãi.
- Regex viết theo **mẫu thông báo thật** do người dùng cung cấp. Mỗi mẫu là một test case trong `test/bank_parser_test.dart`. Trước khi có mẫu thật, làm màn debug (chỉ ở bản debug) ghi lại thông báo từ các app ngân hàng để người dùng copy gửi cho Claude.
- `raw_hash` = hash của package + body + thời điểm làm tròn đến phút.
- Không lưu nội dung gốc của thông báo ngoài màn debug, và không gửi đi đâu.
- Hiện hướng dẫn tắt tối ưu pin cho app nếu cần.

**iOS:** tính năng 3 không làm được, vì iOS không cho app đọc thông báo của app khác. Không làm phần iOS trong phạm vi này.

## Ngoài phạm vi

Đăng nhập, đồng bộ cloud, iOS, nhiều ví, biểu đồ báo cáo, xuất dữ liệu, liên kết ngân hàng qua API.

## Lộ trình triển khai

### Giai đoạn 0 – Khởi tạo
- [ ] Kiểm tra `flutter doctor`. Thiếu gì thì báo người dùng cài (dừng lại hỏi).
- [ ] `flutter create` với package name `com.example.expense_app`, `minSdk` 26, xóa code mẫu.
- [ ] Thêm dependencies, `.gitignore`, `git init`, commit đầu tiên.
- [ ] Dựng khung điều hướng 2 tab và theme.

**Hoàn thành khi:** app trắng có 2 tab chạy trên máy thật (nhờ người dùng xác nhận).

### Giai đoạn 1 – Tính năng 1
- [ ] Models, `app_database.dart` (tạo 4 bảng, seed categories), `formatters.dart` kèm test.
- [ ] `transaction_repository` (thêm, sửa, xóa, lấy theo tháng) kèm test bằng `sqflite_common_ffi`.
- [ ] Hàm dựng danh sách ngày của một tháng (gồm cả ngày trống) kèm test: tháng 28/30/31 ngày, tháng hiện tại.
- [ ] Màn danh sách, form thêm/sửa, xóa có xác nhận, chọn tháng.

**Hoàn thành khi:** thêm 2 giao dịch 1.000.000đ và 3.000.000đ vào ngày 12/10/2025 thì khung ngày đó hiện đúng 2 dòng, các ngày khác chỉ hiện ngày; sửa và xóa hoạt động.

### Giai đoạn 2 – Tính năng 2
- [ ] `budget_repository` gồm truy vấn SUM theo loại và tháng, kèm test: thêm, sửa số tiền, đổi loại, xóa, sang tháng mới.
- [ ] Màn Ngân sách, form hạn mức, sao chép tháng trước, màu cảnh báo.

**Hoàn thành khi:** đặt Ăn uống 1.800.000đ, chi 500.000đ thì hiện "còn 1.300.000đ"; sửa hoặc xóa giao dịch thì con số cập nhật đúng. Toàn bộ test pass.

### Giai đoạn 3 – Tính năng 3
- [x] Cấu hình AndroidManifest (service nghe thông báo, quyền thông báo), màn Cài đặt có trạng thái quyền.
- [ ] Màn debug ghi thông báo. **Dừng lại:** hỏi người dùng tên ngân hàng và nhờ gửi 3–5 mẫu thông báo thật (cả tiền ra và tiền vào).
- [ ] `bank_parser` cùng test cho từng mẫu.
- [ ] `pending_bank_events`, chống trùng, thông báo của app, mở form điền sẵn (cả khi app đang tắt), màn "Chờ phân loại".

**Hoàn thành khi:** người dùng chuyển khoản thật và nhận được thông báo của app với số tiền đúng; bấm vào thì lưu được giao dịch; cùng một thông báo không tạo 2 event.

### Giai đoạn 4 – Hoàn thiện
- [ ] Rà `flutter analyze` về 0 cảnh báo, xóa code thừa, đặt tên app và icon.
- [ ] Viết `README.md` gồm cách chạy, cách cấp quyền, giới hạn iOS.
- [ ] `flutter build apk --release` (dùng debug signing là đủ cho máy cá nhân) và báo đường dẫn file APK.

## Kiểm tra trước mỗi commit

```bash
dart format .
flutter analyze        # phải 0 lỗi
flutter test           # phải pass hết
```

Commit message tiếng Việt, ngắn gọn, ví dụ `Thêm truy vấn tổng chi theo tháng`. Mỗi commit là một đầu việc trọn vẹn.

## Tiến độ

**Giai đoạn hiện tại:** 1–3 đang ghép (cập nhật 2026-12-04)
(Claude cập nhật mục này và tích ô trong Lộ trình sau mỗi giai đoạn.)

- Môi trường: Flutter 3.50.1, JDK 17, Android SDK cài ở `E:\dev`. Mỗi lệnh shell chạy `source /e/dev/env.sh` trước. Format bằng `dart format lib test` (không dùng `dart format .` vì thư mục build có đường dẫn quá dài).
- Đã xong: GĐ0 (chưa thử trên máy thật); phần nền (DB, models, formatters, transaction_repository); Tính năng 1 và 2 đã merge vào `main`.
- Đã nối 2 màn vào `lib/app.dart` và `lib/main.dart` (test widget fail do Scaffold còn đang chạy animation ẩn FAB; sửa bằng cách pump thêm thời gian).
- Tính năng 3: đã merge phần nền (bank_parser luật chung, raw_hash, pending_repository, settings_store); đã có AndroidManifest, màn Cài đặt (trạng thái quyền, chọn ngân hàng, hướng dẫn pin) và màn debug ghi thông báo.
- Đã đổi import sang `material_ui`.
- Việc còn lại: luồng thông báo → pending → thông báo app → form điền sẵn, màn Chờ phân loại; xin người dùng mẫu thông báo thật của **Vietcombank** rồi viết regex; thử trên máy thật; Giai đoạn 4.

## Nhật ký quyết định

- 2026-12-03: Thêm bảng `pending_bank_events` để giao dịch ngân hàng không bị mất nếu người dùng bỏ qua thông báo, và để chống trùng.
- 2026-12-03: Chỉ hỗ trợ Android; tính năng 3 không khả thi trên iOS.
- 2026-12-03: `compileSdk` 37 (flutter_local_notifications yêu cầu), bật core library desugaring.
- 2026-12-03: Icon loại dịch vụ tra từ bảng `kCategoryIcons` (const) để bản release tree-shake được font icon.
- 2026-12-03: Thêm `path` (để ghép đường dẫn DB). Người dùng đồng ý thêm `material_ui` thay cho `flutter/material.dart` (đã deprecated).
- 2026-12-03: `DataChanges` (ChangeNotifier) báo dữ liệu thay đổi giữa các provider.
- 2026-12-04: Quyền thông báo tách sau interface `NotificationPermissions` để test màn Cài đặt bằng bản giả. Nhật ký debug chỉ giữ trong bộ nhớ (tối đa 50), chỉ bật khi `kDebugMode`, ghi mọi app để xác minh package name ngân hàng.
