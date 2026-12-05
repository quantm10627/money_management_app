import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Chạy test giao diện trên cả iOS (nền tảng chính) và Android: chuyển trang,
/// cử chỉ vuốt quay lại và giao diện Material đổi theo nền tảng.
final bothPlatforms = TargetPlatformVariant({
  TargetPlatform.iOS,
  TargetPlatform.android,
});
