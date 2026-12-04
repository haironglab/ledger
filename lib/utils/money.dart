/// 金额工具：底层统一按「分」计算，仅在 UI 渲染时转为元。
class Money {
  /// 单笔上限 9,999,999.99 元，即 999,999,999 分。
  static const int maxAmountCents = 999999999;
  static final _yuanPattern = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$');

  /// 分 → 元字符串（不含符号），如 `12345` → `123.45`。
  static String centsToYuan(int cents) {
    final abs = cents.abs();
    final yuan = abs ~/ 100;
    final fen = (abs % 100).toString().padLeft(2, '0');
    final sign = cents < 0 ? '-' : '';
    return '$sign$yuan.$fen';
  }

  /// 带记账符号：支出 `-12.50`，收入 `+5000.00`。
  static String signed(int cents, String type) {
    final text = centsToYuan(cents);
    return type == 'expense' ? '-$text' : '+$text';
  }

  /// 带人民币符号展示，如 `¥ 12.50`。
  static String yuan(int cents) => '¥ ${centsToYuan(cents)}';

  /// 解析输入金额为「分」。
  ///
  /// 校验规则（与 MVP 对齐）：非空、> 0、最多 2 位小数、不超过上限。
  /// 非法输入返回 `null`。
  static int? parseYuanToCents(String input) {
    final match = _yuanPattern.firstMatch(input.trim());
    if (match == null) return null;

    final yuan = int.tryParse(match[1]!);
    if (yuan == null || yuan > maxAmountCents ~/ 100) return null;

    final fen = int.parse((match[2] ?? '').padRight(2, '0'));
    final cents = yuan * 100 + fen;
    return cents > 0 && cents <= maxAmountCents ? cents : null;
  }
}
