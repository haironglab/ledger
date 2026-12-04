import 'package:material_ui/material_ui.dart';

import '../utils/date_util.dart';

/// 月份切换器：`< 2026年11月 >`，左右箭头切换月份，点击中间弹出年月选择。
class MonthSwitcher extends StatelessWidget {
  final int year;
  final int month;
  final void Function(int year, int month) onChanged;

  const MonthSwitcher({
    super.key,
    required this.year,
    required this.month,
    required this.onChanged,
  });

  VoidCallback? _shiftMonth(int delta) {
    final next = DateTime(year, month + delta);
    if (next.isBefore(DateUtil.firstSupportedDate) ||
        next.isAfter(DateUtil.lastSupportedDate)) {
      return null;
    }
    return () => onChanged(next.year, next.month);
  }

  Future<void> _pick(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateUtil.clampToSupportedDate(DateTime(year, month)),
      firstDate: DateUtil.firstSupportedDate,
      lastDate: DateUtil.lastSupportedDate,
      helpText: '选择月份',
    );
    if (picked != null && context.mounted) {
      onChanged(picked.year, picked.month);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          tooltip: '上个月',
          onPressed: _shiftMonth(-1),
        ),
        TextButton(
          onPressed: () => _pick(context),
          child: Text(
            DateUtil.monthLabel(year, month),
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          tooltip: '下个月',
          onPressed: _shiftMonth(1),
        ),
      ],
    );
  }
}
