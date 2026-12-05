# Chi tiêu

App ghi chi tiêu cá nhân cho Android và iPhone, gọn hơn Money Lover. Dữ liệu
chỉ nằm trên máy: không đăng nhập, không server, không đồng bộ cloud.

## Tính năng

1. **Danh sách giao dịch theo ngày.** Chọn tháng bằng nút trước/sau (mặc định
   tháng hiện tại). Mỗi ngày là một khung, ngày mới nhất ở trên; tháng hiện tại
   chỉ hiện đến hôm nay. Mỗi giao dịch một dòng gồm icon, loại dịch vụ, số tiền
   và giờ (`HH:mm`). Nút `+` để thêm, bấm vào dòng để sửa, vuốt để xóa (có xác
   nhận).
2. **Ngân sách theo loại dịch vụ.** Đặt hạn mức cho từng loại trong từng tháng,
   xem đã chi / hạn mức, số còn lại và thanh tiến độ. Màu cảnh báo khi đạt 80%,
   báo "Vượt X đ" khi quá 100%. Có nút "Sao chép hạn mức tháng trước".
3. **Ngân sách tự tạo** (ver 2). Trong form hạn mức, nhóm "Khác" có chip
   **Tự tạo**: chọn icon, đặt tên (ví dụ "Cà phê"), bấm Xong rồi nhập số tiền.
   Loại mới dùng được cho cả giao dịch.
4. **Bàn phím số** (ver 2, giống Money Lover). Có phím `000`, và tính được
   `+ − × ÷` ngay khi nhập: gõ `100.000 + 50.000`, bấm `=` ra `150.000`. Bấm ✓
   để đóng bàn phím. Nếu lưu khi còn phép tính chưa bấm `=` thì app lấy kết quả.

Loại dịch vụ có sẵn: Ăn uống, Di chuyển, Mua sắm, Hóa đơn, Giải trí, Khác.

## Yêu cầu

- Flutter (đang dùng 3.50) và Android SDK, JDK 17.
- Android 8.0 trở lên (`minSdk` 26), hoặc iPhone chạy iOS 15 trở lên.

## Cách chạy

```bash
flutter pub get
flutter run              # chạy trên máy đang cắm (bật USB debugging)
flutter test             # chạy toàn bộ test
flutter analyze
```

Build APK:

```bash
flutter build apk --debug
flutter build apk --release   # ký bằng debug key, đủ dùng cho máy cá nhân
```

File APK nằm ở `build/app/outputs/flutter-apk/` (`app-debug.apk` hoặc
`app-release.apk`). Copy sang điện thoại và cài (cho phép cài từ nguồn không
xác định nếu máy hỏi).

**Dùng hằng ngày thì cài `app-release.apk`.** Bản debug chạy chậm và giật hơn
nhiều (chỉ để phát triển), lại nặng gần gấp 4 lần.

## Cài lên iPhone (không qua App Store)

Không cần máy Mac: file IPA được build trên máy Mac của GitHub Actions, rồi cài
từ Windows bằng Sideloadly và Apple ID miễn phí.

1. **Build IPA:** đẩy code lên một repo GitHub **riêng tư**, vào tab
   **Actions → "Build iOS (IPA chưa ký)" → Run workflow**. Khoảng 10–15 phút
   sau, tải `ChiTieu-ipa` ở mục **Artifacts** và giải nén ra `ChiTieu.ipa`.
2. **Chuẩn bị Windows:** cài [Sideloadly](https://sideloadly.io), cùng iTunes
   và iCloud bản tải từ trang Apple (không dùng bản Microsoft Store).
3. **Cài:** cắm iPhone vào máy, bấm "Tin cậy" trên điện thoại. Mở Sideloadly,
   kéo `ChiTieu.ipa` vào, nhập Apple ID, bấm Start.
4. **Trên iPhone:**
   - Cài đặt → Cài đặt chung → Quản lý VPN & thiết bị → chọn Apple ID của bạn →
     Tin cậy.
   - iOS 16 trở lên: Cài đặt → Quyền riêng tư & Bảo mật → **Chế độ nhà phát
     triển** → bật, máy sẽ khởi động lại.

**Giới hạn của Apple ID miễn phí:** app chỉ chạy được **7 ngày**, sau đó phải
cài lại bằng Sideloadly (hoặc bật tự làm mới qua Wi-Fi trong Sideloadly).
Cài đè cùng bundle ID thì **dữ liệu vẫn giữ nguyên**; đừng gỡ app trước khi
cài lại, gỡ app là mất dữ liệu. Mỗi Apple ID miễn phí cài tối đa 3 app tự ký.

## Quyền riêng tư

Mọi dữ liệu (giao dịch, ngân sách) chỉ lưu trong SQLite trên máy. App không
gọi mạng, không có analytics.

## Giới hạn

- Không đăng nhập, không đồng bộ: dữ liệu ở máy nào chỉ nằm ở máy đó. Không có
  sao lưu tự động, gỡ app là mất dữ liệu.
- Không lên Google Play hay App Store; chỉ cài tay cho máy cá nhân.
