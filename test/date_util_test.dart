import 'package:flutter_test/flutter_test.dart';
import 'package:ledger_app/utils/date_util.dart';

void main() {
  group('DateUtil.format / parse', () {
    test(
      'format 补零',
      () => expect(DateUtil.format(DateTime(2026, 11, 26)), '2026-11-26'),
    );
    test(
      'parse 往返',
      () => expect(DateUtil.parse('2026-11-26'), DateTime(2026, 11, 26)),
    );
  });

  test('monthLabel', () => expect(DateUtil.monthLabel(2026, 11), '2026年11月'));
  test(
    'monthPrefix',
    () => expect(DateUtil.monthPrefix(2026, 11), '2026-11-%'),
  );

  test('groupHeader 包含月日与星期', () {
    const dateStr = '2026-11-26';
    final d = DateUtil.parse(dateStr);
    const weekdays = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    final expected = '${d.month}月${d.day}日 ${weekdays[d.weekday - 1]}';
    expect(DateUtil.groupHeader(dateStr), expected);
  });
}
