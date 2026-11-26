import 'package:material_ui/material_ui.dart';

/// 分类图标名 → Material IconData（与数据库 `categories.icon` 字段对应）。
IconData categoryIcon(String name) {
  switch (name) {
    case 'restaurant':
      return Icons.restaurant;
    case 'directions_bus':
      return Icons.directions_bus;
    case 'shopping_bag':
      return Icons.shopping_bag;
    case 'home':
      return Icons.home;
    case 'sports_esports':
      return Icons.sports_esports;
    case 'local_hospital':
      return Icons.local_hospital;
    case 'menu_book':
      return Icons.menu_book;
    case 'more_horiz':
      return Icons.more_horiz;
    case 'payments':
      return Icons.payments;
    case 'work':
      return Icons.work;
    case 'trending_up':
      return Icons.trending_up;
    case 'redeem':
      return Icons.redeem;
    default:
      return Icons.category;
  }
}
