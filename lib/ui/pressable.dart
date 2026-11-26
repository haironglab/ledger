import 'package:material_ui/material_ui.dart';

import '../utils/motion.dart';

/// 纯视觉按压反馈包装：按下时轻微缩放，松开恢复。
///
/// 使用 [Listener] 而非手势竞技场，因此可以安全包裹任意可点击组件
/// （ListTile、InkWell、FloatingActionButton 等），不影响其原有点击行为。
/// 缩放从 1.0 → 0.97，而非 0。
class PressableScale extends StatefulWidget {
  final Widget child;
  final bool enabled;

  const PressableScale({
    super.key,
    required this.child,
    this.enabled = true,
  });

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = reduceMotion(context);
    return Listener(
      onPointerDown: widget.enabled ? (_) => _setPressed(true) : null,
      onPointerUp: widget.enabled ? (_) => _setPressed(false) : null,
      onPointerCancel: widget.enabled ? (_) => _setPressed(false) : null,
      child: AnimatedScale(
        scale: reduce ? 1.0 : (_pressed ? 0.97 : 1.0),
        duration: reduce ? Duration.zero : Motion.press,
        curve: Motion.easeOut,
        child: widget.child,
      ),
    );
  }
}
