import 'category.dart';

/// 月度收支汇总。
class MonthlySummary {
  final int expenseCents;
  final int incomeCents;
  final int count;

  const MonthlySummary({
    required this.expenseCents,
    required this.incomeCents,
    required this.count,
  });

  int get balanceCents => incomeCents - expenseCents;

  static const empty = MonthlySummary(
    expenseCents: 0,
    incomeCents: 0,
    count: 0,
  );
}

/// 单个分类在指定月份、指定类型下的聚合结果。
class CategoryAggregate {
  final Category category;
  final int totalCents;
  final int count;

  const CategoryAggregate({
    required this.category,
    required this.totalCents,
    required this.count,
  });
}
