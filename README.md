# Chi tiêu

App Android ghi chi tiêu cá nhân, gọn hơn Money Lover. Dữ liệu chỉ nằm trên máy:
không đăng nhập, không server, không đồng bộ cloud.

## Tính năng

1. **Danh sách giao dịch theo ngày.** Chọn tháng bằng nút trước/sau (mặc định
   tháng hiện tại). Mỗi ngày là một khung, ngày mới nhất ở trên; tháng hiện tại
   chỉ hiện đến hôm nay. Mỗi giao dịch một dòng gồm icon, loại dịch vụ, số tiền
   và giờ (`HH:mm`). Nút `+` để thêm, bấm vào dòng để sửa, vuốt để xóa (có xác
   nhận).
2. **Ngân sách theo loại dịch vụ.** Đặt hạn mức cho từng loại trong từng tháng,
   xem đã chi / hạn mức, số còn lại và thanh tiến độ. Màu cảnh báo khi đạt 80%,
   báo "Vượt X đ" khi quá 100%. Có nút "Sao chép hạn mức tháng trước".
3. **Bắt thông báo ngân hàng (chỉ Android).** App đọc thông báo biến động số dư
   của ngân hàng bạn chọn. Khi có khoản tiền ra, app gửi thông báo "Bạn vừa chi
   …đ – bấm để phân loại"; bấm vào sẽ mở form đã điền sẵn số tiền và thời gian.
   Khoản chưa phân loại vẫn được giữ trong màn "Chờ phân loại" để xử lý sau
   hoặc bỏ qua. Tiền vào, OTP và tin khuyến mãi bị bỏ qua; cùng một thông báo
   không bị ghi hai lần.

Loại dịch vụ có sẵn: Ăn uống, Di chuyển, Mua sắm, Hóa đơn, Giải trí, Khác.

## Yêu cầu

- Flutter (đang dùng 3.50) và Android SDK, JDK 17.
- Điện thoại Android 8.0 trở lên (`minSdk` 26).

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

## Cấp quyền cho tính năng 3

Mở app, bấm icon cài đặt trên thanh tiêu đề:

1. **Truy cập thông báo:** bấm "Mở cài đặt", tìm "Chi tiêu" trong danh sách và
   bật. Quay lại app, trạng thái sẽ đổi thành "Đã bật".
2. **Hiện thông báo của app:** trên Android 13 trở lên, bấm "Cho phép" để app
   được gửi thông báo nhắc phân loại.
3. **Ngân hàng của bạn:** tích chọn ngân hàng/ví bạn dùng. App chỉ đọc thông
   báo của các app đã chọn.

### Tắt tối ưu pin

Nếu app không nhận được thông báo ngân hàng khi chạy nền:

- Chung: Cài đặt điện thoại → Ứng dụng → Chi tiêu → Pin → chọn "Không hạn
  chế" (hoặc tắt "Tối ưu hóa pin").
- **Xiaomi (MIUI/HyperOS):** bật "Tự khởi chạy" cho Chi tiêu, và trong Tiết
  kiệm pin chọn "Không hạn chế". Có thể khóa app trong màn đa nhiệm.
- **Oppo / Realme (ColorOS):** Cài đặt → Pin → cho phép "Hoạt động nền" và
  "Tự khởi chạy" cho Chi tiêu.
- **Samsung (One UI):** Cài đặt → Chăm sóc thiết bị → Pin → giới hạn sử dụng
  nền: bỏ Chi tiêu khỏi "Ứng dụng ngủ"/"Ngủ sâu", thêm vào "Ứng dụng không bao
  giờ ngủ".

Tên mục có thể khác đôi chút tùy phiên bản hệ điều hành.

## Quyền riêng tư

- Mọi dữ liệu (giao dịch, ngân sách, cài đặt) chỉ lưu trong SQLite và file cài
  đặt trên máy. App không gọi mạng, không có analytics.
- App không lưu nội dung gốc của thông báo ngân hàng; chỉ giữ số tiền, thời
  điểm, tên ngân hàng và một mã hash để chống trùng. Riêng bản debug có màn
  "Nhật ký thông báo" để lấy mẫu phục vụ viết luật đọc; màn này không có trong
  bản release.

## Giới hạn

- **Không hỗ trợ iOS:** iOS không cho app đọc thông báo của app khác, nên tính
  năng 3 không làm được. App chỉ build cho Android.
- **Đọc thông báo ngân hàng mới có luật chung** cho dạng "biến động số dư" phổ
  biến (số tiền có dấu `+`/`-` hoặc chữ "tăng/giảm" kèm đơn vị tiền). Luật riêng
  cho Vietcombank sẽ được viết khi có mẫu thông báo thật. Một số package name
  ngân hàng trong danh sách chưa được xác minh trên máy thật.
