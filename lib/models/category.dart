/// 内置分类实体，对应 `categories` 表。
class Category {
  final int id;
  final String name;

  /// `expense`（支出）或 `income`（收入）。
  final String type;

  /// 图标名，用于映射到 Material Icons（如 `restaurant`）。
  final String icon;

  /// 颜色值（ARGB，int 形式），UI 层通过 `Color(color)` 还原。
  final int color;
  final int sortOrder;

  const Category({
    required this.id,
    required this.name,
    required this.type,
    required this.icon,
    required this.color,
    required this.sortOrder,
  });

  factory Category.fromMap(Map<String, Object?> map) {
    return Category(
      id: map['id'] as int,
      name: map['name'] as String,
      type: map['type'] as String,
      icon: map['icon'] as String,
      color: map['color'] as int,
      sortOrder: map['sort_order'] as int,
    );
  }
}
