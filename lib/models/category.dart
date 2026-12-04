import 'package:material_ui/material_ui.dart';

/// Các icon được phép dùng cho loại dịch vụ. Dùng bảng tra hằng số thay vì
/// `IconData(codePoint)` để bản release vẫn tree-shake được font icon.
const List<IconData> kCategoryIcons = [
  Icons.restaurant,
  Icons.directions_car,
  Icons.shopping_bag,
  Icons.receipt_long,
  Icons.movie,
  Icons.more_horiz,
];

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
