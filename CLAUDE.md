# CLAUDE.md – App quản lý chi tiêu cá nhân

## Nhiệm vụ

Claude **tự thực hiện toàn bộ quy trình** xây dựng app, từ tạo project đến file APK release và IPA cho iPhone: viết code, viết test, chạy kiểm tra, sửa lỗi, commit. Người dùng chỉ làm những việc mà AI không làm thay được (xem mục "Khi nào dừng lại hỏi").

- App ghi chi tiêu cá nhân cho Android và iPhone, chỉ dùng cá nhân (không lên Google Play/App Store), đơn giản hơn Money Lover, có 2 tính năng. Tính năng đọc thông báo ngân hàng đã bị bỏ (2026-12-04). Bản ver 2 (2026-12-05) thêm ngân sách tự tạo, bàn phím số và tối ưu độ mượt.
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

- Cần thao tác trên **điện thoại thật**: cắm máy, bật USB debugging, cài IPA bằng Sideloadly, tin cậy nhà phát triển trên iPhone.
- Cần tài khoản: tạo repo GitHub riêng tư, push, chạy workflow, Apple ID.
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
| Framework | Flutter (Dart), Android `minSdk` 26 và iOS 15+ |
| Cơ sở dữ liệu | SQLite qua `sqflite`, viết SQL thủ công, không dùng ORM |
| Test database | `sqflite_common_ffi` (dev dependency) để chạy SQLite trong unit test |
| Quản lý state | `provider` |
| Định dạng ngày, tiền | `intl` (locale `vi_VN`) |
| Giao diện | `material_ui` (thay `flutter/material.dart` đã deprecated) |
| Build iOS | GitHub Actions `macos-latest` (`.github/workflows/ios.yml`), IPA chưa ký, cài bằng Sideloadly + Apple ID miễn phí |

Dữ liệu chỉ lưu trên máy: không có server, không đăng nhập, không đồng bộ cloud.

## Cấu trúc thư mục

```
lib/
  main.dart
  app.dart                  # MaterialApp, theme, điều hướng
  models/                   # Category, TransactionItem, Budget
  data/
    app_database.dart       # mở DB, onCreate, seed categories
    transaction_repository.dart
    budget_repository.dart
  providers/                # ChangeNotifier cho từng màn hình
  screens/
    transactions_screen.dart   # tính năng 1
    transaction_form_screen.dart
    budgets_screen.dart        # tính năng 2
    budget_form_screen.dart
    category_form_screen.dart  # tạo ngân sách riêng (ver 2)
  widgets/                  # DaySection, TransactionTile, BudgetProgress,
                            # MoneyKeypad, AmountField
  utils/formatters.dart     # tiền, giờ, tháng
  utils/amount_expression.dart  # logic bàn phím số (+ − × ÷)
test/
```

## Thiết kế dữ liệu (DB version 1, 3 bảng)

| Bảng | Cột | Ghi chú |
| --- | --- | --- |
| `categories` | `id`, `name`, `icon` | Seed (id 1–6): Ăn uống, Di chuyển, Mua sắm, Hóa đơn, Giải trí, Khác. id > 6 là loại người dùng tự tạo. `icon` là `codePoint` của một icon trong `kCategoryIcons` |
| `transactions` | `id`, `amount`, `category_id`, `note`, `created_at` | |
| `budgets` | `id`, `category_id`, `month`, `limit_amount` | `UNIQUE(category_id, month)` |

### Quy ước bắt buộc

- Tiền (`amount`, `limit_amount`) là **số nguyên VND**, không dùng `double`.
- Thời gian (`created_at`) là **mili giây** từ epoch, theo giờ máy.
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
Thanh điều hướng dưới có 2 tab: **Giao dịch** và **Ngân sách**. Nút `+` ở tab Giao dịch mở form thêm giao dịch.

### 1. Danh sách giao dịch theo ngày
- Có nút chọn tháng (trước/sau), mặc định là tháng hiện tại.
- Mỗi ngày trong tháng là một khung, ngày mới nhất ở trên. Với tháng hiện tại thì chỉ hiện đến hôm nay.
- Ngày có giao dịch: mỗi giao dịch một dòng `icon – tên dịch vụ – số tiền – HH:mm`, sắp theo giờ.
- Ngày không có giao dịch: chỉ hiện tiêu đề ngày (ví dụ `Thứ Hai, 12/10/2025`).
- Bấm vào dòng để sửa, vuốt sang để xóa (có xác nhận).
- Form gồm: số tiền (bắt buộc, > 0, nhập bằng bàn phím số riêng của app, tự thêm dấu chấm ngăn cách), loại dịch vụ (bắt buộc), ngày giờ (mặc định là bây giờ), ghi chú (tùy chọn).
- Bàn phím số (kiểu Money Lover): `0–9`, `000`, `C`, `⌫`, `+ − × ÷`, nút ✓ thành `=` khi có phép tính. Thêm mới thì mở sẵn; Back hoặc bấm ô khác thì đóng.

### 2. Ngân sách theo loại dịch vụ
- Tab Ngân sách liệt kê các loại đã đặt hạn mức trong tháng đang chọn: tên, đã chi / hạn mức, còn lại, thanh tiến độ.
- Màu: dưới 80% là bình thường, từ 80% đến 100% là cảnh báo, trên 100% là vượt (hiện "Vượt X đ").
- Thêm hoặc sửa hạn mức cho một loại trong một tháng. Có nút "Sao chép hạn mức tháng trước".
- Form hạn mức chọn loại bằng chip. Nhóm "Khác" gồm loại Khác, các loại tự tạo và chip "Tự tạo": mở màn có 2 dòng (dòng 1 chọn icon, dòng 2 nhập tên, không trùng tên), bấm Xong thì quay ra form nhập số tiền. Loại tự tạo dùng được cho cả giao dịch.

## Ngoài phạm vi

Đăng nhập, đồng bộ cloud, đọc thông báo ngân hàng, đưa lên Google Play/App Store, nhiều ví, biểu đồ báo cáo, xuất dữ liệu, liên kết ngân hàng qua API.

## Lộ trình triển khai

### Giai đoạn 0 – Khởi tạo
- [x] Kiểm tra `flutter doctor`. Thiếu gì thì báo người dùng cài (dừng lại hỏi).
- [x] `flutter create` với package name `com.example.expense_app`, `minSdk` 26, xóa code mẫu.
- [x] Thêm dependencies, `.gitignore`, `git init`, commit đầu tiên.
- [x] Dựng khung điều hướng 2 tab và theme.

**Hoàn thành khi:** app trắng có 2 tab chạy trên máy thật (nhờ người dùng xác nhận).

### Giai đoạn 1 – Tính năng 1
- [x] Models, `app_database.dart` (tạo 3 bảng, seed categories), `formatters.dart` kèm test.
- [x] `transaction_repository` (thêm, sửa, xóa, lấy theo tháng) kèm test bằng `sqflite_common_ffi`.
- [x] Hàm dựng danh sách ngày của một tháng (gồm cả ngày trống) kèm test: tháng 28/30/31 ngày, tháng hiện tại.
- [x] Màn danh sách, form thêm/sửa, xóa có xác nhận, chọn tháng.

**Hoàn thành khi:** thêm 2 giao dịch 1.000.000đ và 3.000.000đ vào ngày 12/10/2025 thì khung ngày đó hiện đúng 2 dòng, các ngày khác chỉ hiện ngày; sửa và xóa hoạt động.

### Giai đoạn 2 – Tính năng 2
- [x] `budget_repository` gồm truy vấn SUM theo loại và tháng, kèm test: thêm, sửa số tiền, đổi loại, xóa, sang tháng mới.
- [x] Màn Ngân sách, form hạn mức, sao chép tháng trước, màu cảnh báo.

**Hoàn thành khi:** đặt Ăn uống 1.800.000đ, chi 500.000đ thì hiện "còn 1.300.000đ"; sửa hoặc xóa giao dịch thì con số cập nhật đúng. Toàn bộ test pass.

### Giai đoạn 3 – iPhone (thay cho tính năng đọc thông báo ngân hàng, đã bỏ)
- [x] Bỏ toàn bộ code tính năng 3 (parser, pending, màn Cài đặt, package thông báo).
- [x] Thêm nền tảng iOS, tên "Chi tiêu", icon ví; workflow GitHub Actions build IPA chưa ký.
- [ ] **Dừng lại:** nhờ người dùng tạo repo GitHub riêng tư, push, chạy workflow.
- [ ] Người dùng cài IPA bằng Sideloadly, xác nhận app chạy trên iPhone.

**Hoàn thành khi:** app chạy trên iPhone thật, thêm/sửa/xóa giao dịch và ngân sách được; cài lại sau 7 ngày vẫn còn dữ liệu.

### Giai đoạn 4 – Hoàn thiện
- [x] Rà `flutter analyze` về 0 cảnh báo, xóa code thừa, đặt tên app và icon.
- [x] Viết `README.md` gồm cách chạy, cách cài lên iPhone, giới hạn.
- [x] `flutter build apk --release` (dùng debug signing là đủ cho máy cá nhân) và báo đường dẫn file APK.

### Giai đoạn 5 – Ver 2 (yêu cầu ngày 2026-12-05)
- [x] Ngân sách tự tạo: trong nhóm "Khác" của form hạn mức, người dùng tự tạo loại riêng (dòng 1 chọn icon, dòng 2 nhập tên), xong ra ngoài nhập số tiền.
- [x] Bàn phím số nhập tiền, tham khảo bàn phím của Money Lover.
- [x] Tối ưu độ mượt: bỏ bàn phím hệ thống ở ô tiền, mỗi lần tải lại chỉ dựng giao diện một lần.
- [ ] Người dùng thử bản release trên máy thật, xác nhận đã hết lag.

**Hoàn thành khi:** tạo được loại "Cà phê" với icon riêng, đặt hạn mức và thêm giao dịch cho loại đó; nhập `100.000 + 50.000` trên bàn phím ra `150.000`; người dùng xác nhận app mượt trên máy thật.

## Kiểm tra trước mỗi commit

```bash
dart format lib test
flutter analyze        # phải 0 lỗi
flutter test           # phải pass hết
```

Commit message tiếng Việt, ngắn gọn, ví dụ `Thêm truy vấn tổng chi theo tháng`. Mỗi commit là một đầu việc trọn vẹn.

## Tiến độ

**Giai đoạn hiện tại:** 5 – Ver 2 đã code xong, chờ người dùng thử trên máy thật (cập nhật 2026-12-05)
(Claude cập nhật mục này và tích ô trong Lộ trình sau mỗi giai đoạn.)

- Môi trường: Flutter 3.50.1, JDK 17, Android SDK cài ở `E:\dev`. Mỗi lệnh shell chạy `source /e/dev/env.sh` trước. Format bằng `dart format lib test` (không dùng `dart format .` vì thư mục build có đường dẫn quá dài). Máy không có `gh` CLI.
- Đã xong: GĐ0 (chưa thử trên máy thật), tính năng 1 và 2, nối vào khung app, đổi sang `material_ui`, tên app + icon (Android adaptive, iOS PNG), README, nền tảng iOS + workflow build IPA, APK release, ver 2 (ngân sách tự tạo, bàn phím số, tối ưu). Code đã push lên repo GitHub riêng tư (`origin`); workflow tự build IPA khi push lên `main`.
- Tính năng đọc thông báo ngân hàng đã bị bỏ theo yêu cầu người dùng; code cũ còn trong lịch sử Git (trước commit `1bf7533`).
- Việc còn lại: người dùng push các commit ver 2, tải IPA từ Actions rồi cài bằng Sideloadly; thử bản release trên máy thật (Android và iPhone), xác nhận hết lag.

## Nhật ký quyết định

- 2026-12-03: Thêm bảng `pending_bank_events` để giao dịch ngân hàng không bị mất nếu người dùng bỏ qua thông báo, và để chống trùng.
- 2026-12-03: Chỉ hỗ trợ Android; tính năng 3 không khả thi trên iOS.
- 2026-12-03: `compileSdk` 37 (flutter_local_notifications yêu cầu), bật core library desugaring.
- 2026-12-03: Icon loại dịch vụ tra từ bảng `kCategoryIcons` (const) để bản release tree-shake được font icon.
- 2026-12-03: Thêm `path` (để ghép đường dẫn DB). Người dùng đồng ý thêm `material_ui` thay cho `flutter/material.dart` (đã deprecated).
- 2026-12-03: `DataChanges` (ChangeNotifier) báo dữ liệu thay đổi giữa các provider.
- 2026-12-04: Quyền thông báo tách sau interface `NotificationPermissions` để test màn Cài đặt bằng bản giả. Nhật ký debug chỉ giữ trong bộ nhớ (tối đa 50), chỉ bật khi `kDebugMode`, ghi mọi app để xác minh package name ngân hàng.
- 2026-12-04: Người dùng bỏ tính năng đọc thông báo ngân hàng. Xóa luôn bảng `pending_bank_events` và cột `source` (app chưa từng cài lên máy thật nên không cần migration); trả `compileSdk` về mặc định, gỡ desugaring.
- 2026-12-04: Người dùng muốn dùng trên iPhone, không lên App Store, chọn Apple ID miễn phí. Build IPA chưa ký trên GitHub Actions macOS (chỉ chạy tay để tiết kiệm phút), cài bằng Sideloadly; app hết hạn sau 7 ngày, cài đè giữ dữ liệu. Icon iOS vẽ bằng PIL từ cùng thiết kế với icon Android.
- 2026-12-05: Ver 2. Loại tự tạo lưu luôn vào bảng `categories` (id > 6), không đổi schema nên không cần migration. Icon chỉ chọn trong `kCategoryIcons` (const, 36 icon) để vẫn tree-shake được. Trùng tên so bằng Dart (`toLowerCase` hỗ trợ tiếng Việt, `lower()` của SQLite thì không).
- 2026-12-05: Bàn phím số là widget trong form (không phải bottom sheet): không có overlay và không làm form co giãn như bàn phím hệ thống. Biểu thức tính bằng `BigInt`, `×` `÷` tính trước, chia làm tròn đến đồng; lưu khi còn phép tính treo thì lấy kết quả. Form đổi từ `ListView` sang `SingleChildScrollView` vì `ListView` gỡ các ô ngoài màn hình nên `Form.validate()` bỏ sót.
- 2026-12-05: Lag chủ yếu do chạy bản debug (JIT) và bàn phím hệ thống. Khuyên dùng APK release; provider chỉ báo "đang tải" ở lần tải đầu.
- 2026-12-05: iOS là nền tảng chính. Test giao diện chạy cả iOS và Android (`bothPlatforms`). Nút Back đóng bàn phím số chỉ áp dụng Android; trên iOS chặn pop sẽ khóa cử chỉ vuốt quay lại.
