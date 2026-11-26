import 'package:material_ui/material_ui.dart';

import '../utils/motion.dart';

/// 「记一笔」页面转场：从底部轻微上滑 + 淡入，退出沿原路返回。
///
/// 空间一致性：FAB 位于底部，新增页从底部进入，退场路径与入场对称。
Route<T> slideUpRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: Motion.page,
    reverseTransitionDuration: Motion.page,
    pageBuilder: (context, animation, secondary) => page,
    transitionsBuilder: (context, animation, secondary, child) {
      if (reduceMotion(context)) return child;

      final curved = CurvedAnimation(
        parent: animation,
        curve: Motion.easeOut,
        reverseCurve: Motion.easeOut,
      );
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.12),
          end: Offset.zero,
        ).animate(curved),
        child: FadeTransition(opacity: curved, child: child),
      );
    },
  );
}
