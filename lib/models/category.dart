import 'package:material_ui/material_ui.dart';

/// Các icon được phép dùng cho loại dịch vụ. Dùng bảng tra hằng số thay vì
/// `IconData(codePoint)` để bản release vẫn tree-shake được font icon.
/// 6 icon đầu là của loại có sẵn; cả bảng là lựa chọn khi người dùng tự tạo.
const List<IconData> kCategoryIcons = [
  Icons.restaurant,
  Icons.directions_car,
  Icons.shopping_bag,
  Icons.receipt_long,
  Icons.movie,
  Icons.more_horiz,
  Icons.local_cafe,
  Icons.fastfood,
  Icons.local_grocery_store,
  Icons.home,
  Icons.bolt,
  Icons.water_drop,
  Icons.wifi,
  Icons.phone_android,
  Icons.local_gas_station,
  Icons.two_wheeler,
  Icons.flight,
  Icons.hotel,
  Icons.school,
  Icons.menu_book,
  Icons.fitness_center,
  Icons.sports_esports,
  Icons.music_note,
  Icons.pets,
  Icons.child_care,
  Icons.favorite,
  Icons.medical_services,
  Icons.spa,
  Icons.checkroom,
  Icons.card_giftcard,
  Icons.celebration,
  Icons.savings,
  Icons.work,
  Icons.build,
  Icons.local_bar,
  Icons.volunteer_activism,
];

/// Số loại có sẵn (seed, id 1–6). Loại có id lớn hơn là người dùng tự tạo.
const int kSeedCategoryCount = 6;

/// Độ dài tối đa tên loại người dùng tự tạo.
const int kCategoryNameMaxLength = 30;

IconData categoryIconFor(int codePoint) => kCategoryIcons.firstWhere(
  (icon) => icon.codePoint == codePoint,
  orElse: () => Icons.category,
);

/// Loại dịch vụ (Ăn uống, Di chuyển...). `icon` là codePoint của Material Icon.
class Category {
  final int id;
  final String name;
  final int icon;

  const Category({required this.id, required this.name, required this.icon});

  IconData get iconData => categoryIconFor(icon);

  /// Người dùng tự tạo (thuộc nhóm "Khác" trong form hạn mức).
  bool get isCustom => id > kSeedCategoryCount;

  factory Category.fromMap(Map<String, Object?> map) => Category(
    id: map['id'] as int,
    name: map['name'] as String,
    icon: map['icon'] as int,
  );

  Map<String, Object?> toMap() => {'id': id, 'name': name, 'icon': icon};

  @override
  bool operator ==(Object other) =>
      other is Category &&
      other.id == id &&
      other.name == name &&
      other.icon == icon;

  @override
  int get hashCode => Object.hash(id, name, icon);
}
