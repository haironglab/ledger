/// 日期工具：账单日期统一按设备本地日期处理，避免 UTC 时区偏移。
class DateUtil {
  static final firstSupportedDate = DateTime(2000);
  static final lastSupportedDate = DateTime(2100, 12, 31);

  static DateTime clampToSupportedDate(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    if (day.isBefore(firstSupportedDate)) return firstSupportedDate;
    if (day.isAfter(lastSupportedDate)) return lastSupportedDate;
    return day;
  }

  static const List<String> _weekdays = [
    '周一',
    '周二',
    '周三',
    '周四',
    '周五',
    '周六',
    '周日',
  ];

  /// `DateTime` → `YYYY-MM-DD` 本地日期字符串。
  static String format(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  /// 当天本地日期字符串。
  static String today() => format(DateTime.now());

  /// `YYYY-MM-DD` → `DateTime`（本地零点）。
  static DateTime parse(String s) {
    final parts = s.split('-');
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  /// 月份标签，如 `2026年11月`。
  static String monthLabel(int year, int month) => '$year年$month月';

  /// 日期分组头，如 `11月26日 周四`。
  static String groupHeader(String dateStr) {
    final d = parse(dateStr);
    return '${d.month}月${d.day}日 ${_weekdays[d.weekday - 1]}';
  }

  /// 月份前缀，用于 SQL `LIKE` 查询，如 `2026-11-%`。
  static String monthPrefix(int year, int month) {
    final m = month.toString().padLeft(2, '0');
    return '$year-$m-%';
  }
}
