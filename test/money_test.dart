import 'package:flutter_test/flutter_test.dart';
import 'package:ledger_app/utils/money.dart';

void main() {
  group('Money.centsToYuan', () {
    test('整数元', () => expect(Money.centsToYuan(12345), '123.45'));
    test('不足一元补零', () => expect(Money.centsToYuan(5), '0.05'));
    test('零值', () => expect(Money.centsToYuan(0), '0.00'));
    test('负数', () => expect(Money.centsToYuan(-12345), '-123.45'));
  });

  group('Money.signed', () {
    test('支出为负', () => expect(Money.signed(1250, 'expense'), '-12.50'));
    test('收入为正', () => expect(Money.signed(500000, 'income'), '+5000.00'));
  });

  group('Money.parseYuanToCents', () {
    test('两位小数', () => expect(Money.parseYuanToCents('12.50'), 1250));
    test('一位小数', () => expect(Money.parseYuanToCents('0.5'), 50));
    test('整数', () => expect(Money.parseYuanToCents('8'), 800));
    test('零不合法', () => expect(Money.parseYuanToCents('0'), isNull));
    test('负数不合法', () => expect(Money.parseYuanToCents('-1'), isNull));
    test('超过两位小数不合法', () => expect(Money.parseYuanToCents('12.345'), isNull));
    test('空串不合法', () => expect(Money.parseYuanToCents(''), isNull));
    test('非数字不合法', () => expect(Money.parseYuanToCents('abc'), isNull));
    test('上限合法', () => expect(Money.parseYuanToCents('9999999.99'), 999999999));
    test('超过上限不合法', () => expect(Money.parseYuanToCents('10000000'), isNull));
    test('超长数字返回 null 而不是抛异常', () {
      expect(Money.parseYuanToCents('9' * 310), isNull);
    });
    test('金额以分为单位精确解析', () {
      expect(Money.parseYuanToCents(' 0000001.01 '), 101);
      expect(Money.parseYuanToCents('0.01'), 1);
    });
  });
}
