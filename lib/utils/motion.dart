import 'package:material_ui/material_ui.dart';

/// 统一动效令牌。
///
/// 遵循 Emil Kowalski 的动画规范：
/// - 入场/退场用强 ease-out，不在 UI 上用 ease-in；
/// - UI 动画时长控制在 300ms 以内；
/// - 列表元素错峰入场，间隔 30~80ms。
class Motion {
  Motion._();

  /// 强 ease-out（cubic-bezier(0.23, 1, 0.32, 1)）。
  static const Curve easeOut = Cubic(0.23, 1, 0.32, 1);

  /// 强 ease-in-out（cubic-bezier(0.77, 0, 0.175, 1)），用于屏幕内的移动。
  static const Curve easeInOut = Cubic(0.77, 0, 0.175, 1);

  /// 按钮按压反馈。
  static const Duration press = Duration(milliseconds: 140);

  /// 小元素（图标、tooltip）。
  static const Duration quick = Duration(milliseconds: 180);

  /// 常规 UI 元素。
  static const Duration standard = Duration(milliseconds: 240);

  /// 页面转场。
  static const Duration page = Duration(milliseconds: 280);

  /// 列表项错峰入场间隔。
  static const Duration stagger = Duration(milliseconds: 40);
}

/// 系统「移除动画」设置是否开启（Android/iOS 无障碍设置）。
bool reduceMotion(BuildContext context) =>
    MediaQuery.of(context).disableAnimations;
